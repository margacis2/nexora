package com.nexora.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.nio.file.Files
import java.util.Locale
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

/**
 * Foreground DataSync Service executing cancellable, resumable file jobs
 * (atomic `.part` copy/move, `.nexora_trash` undo/restore with 30-day expiry,
 * conflict prompts, batch rename, and Zip-Slip-safe ZIP archive operations).
 */
class NexoraFileJobService : Service() {

    companion object {
        const val CHANNEL_ID = "nexora_file_jobs"
        const val NOTIFICATION_ID = 7082

        const val ACTION_CANCEL_JOB = "com.nexora.app.filejob.CANCEL"
        const val ACTION_TOGGLE_PAUSE = "com.nexora.app.filejob.PAUSE_RESUME"
        const val EXTRA_JOB_ID = "jobId"

        const val TRASH_RETENTION_MS = 30L * 24L * 3600L * 1000L
        const val TRASH_DIR_NAME = ".nexora_trash"
        const val TRASH_INDEX_NAME = ".trash_index.json"

        @Volatile
        var progressListener: ((FileJobProgressEvent) -> Unit)? = null

        private val jobQueue = ArrayDeque<FileJobSpec>()
        private val queueLock = Any()
        private val controls = ConcurrentHashMap<String, JobControl>()

        private class JobControl {
            val paused = AtomicBoolean(false)
            val cancelled = AtomicBoolean(false)
            @Volatile
            var conflictDecision: CompletableDeferred<Pair<FileConflictPolicy, Boolean>>? = null
        }

        fun enqueue(context: Context, spec: FileJobSpec) {
            val ctrl = JobControl()
            controls[spec.jobId] = ctrl
            synchronized(queueLock) {
                jobQueue.addLast(spec)
            }
            emitProgress(
                FileJobProgressEvent(
                    jobId = spec.jobId,
                    type = spec.type,
                    state = FileJobState.QUEUED,
                    processedItems = 0,
                    totalItems = spec.sourcePaths.size.toLong(),
                    processedBytes = 0,
                    totalBytes = 0,
                    currentItemName = "",
                ),
            )
            val intent = Intent(context, NexoraFileJobService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun pauseOrResume(jobId: String, pause: Boolean) {
            controls[jobId]?.paused?.set(pause)
        }

        fun cancel(jobId: String) {
            val ctrl = controls[jobId] ?: return
            ctrl.cancelled.set(true)
            ctrl.paused.set(false)
            ctrl.conflictDecision?.complete(Pair(FileConflictPolicy.SKIP, true))
        }

        fun resolveConflict(jobId: String, policy: FileConflictPolicy, applyToAll: Boolean) {
            controls[jobId]?.conflictDecision?.complete(Pair(policy, applyToAll))
        }

        private fun emitProgress(event: FileJobProgressEvent) {
            CoroutineScope(Dispatchers.Main).launch {
                progressListener?.invoke(event)
            }
        }

        fun loadTrashRecords(trashRootPath: String): List<TrashEntryRecord> {
            val trashDir = File(trashRootPath, TRASH_DIR_NAME)
            val indexFile = File(trashDir, TRASH_INDEX_NAME)
            if (!indexFile.exists()) return emptyList()
            return try {
                val arr = JSONArray(indexFile.readText(Charsets.UTF_8))
                val out = mutableListOf<TrashEntryRecord>()
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val trashedPath = obj.optString("trashedPath")
                    if (trashedPath.isBlank() || !File(trashedPath).exists()) continue
                    out.add(
                        TrashEntryRecord(
                            id = obj.optString("id"),
                            originalPath = obj.optString("originalPath"),
                            trashedPath = trashedPath,
                            name = obj.optString("name"),
                            isDirectory = obj.optBoolean("isDirectory", false),
                            sizeBytes = obj.optLong("sizeBytes", 0L),
                            deletedAtMs = obj.optLong("deletedAtMs", 0L),
                            expiresAtMs = obj.optLong("expiresAtMs", 0L),
                        ),
                    )
                }
                out
            } catch (_: Exception) {
                emptyList()
            }
        }

        fun saveTrashRecords(trashRootPath: String, records: List<TrashEntryRecord>) {
            val trashDir = File(trashRootPath, TRASH_DIR_NAME)
            if (!trashDir.exists()) trashDir.mkdirs()
            val arr = JSONArray()
            for (r in records) {
                arr.put(
                    JSONObject().apply {
                        put("id", r.id)
                        put("originalPath", r.originalPath)
                        put("trashedPath", r.trashedPath)
                        put("name", r.name)
                        put("isDirectory", r.isDirectory)
                        put("sizeBytes", r.sizeBytes)
                        put("deletedAtMs", r.deletedAtMs)
                        put("expiresAtMs", r.expiresAtMs)
                    },
                )
            }
            val tmp = File(trashDir, "$TRASH_INDEX_NAME.part")
            tmp.writeText(arr.toString(), Charsets.UTF_8)
            val target = File(trashDir, TRASH_INDEX_NAME)
            if (!tmp.renameTo(target)) {
                target.writeText(arr.toString(), Charsets.UTF_8)
                tmp.delete()
            }
        }

        fun purgeExpired(trashRootPath: String, nowMs: Long): Int {
            val current = loadTrashRecords(trashRootPath)
            var removed = 0
            val kept = mutableListOf<TrashEntryRecord>()
            for (item in current) {
                if (item.expiresAtMs <= nowMs) {
                    deleteRecursivelySafe(File(item.trashedPath))
                    removed++
                } else {
                    kept.add(item)
                }
            }
            saveTrashRecords(trashRootPath, kept)
            return removed
        }

        fun emptyAllTrash(trashRootPath: String): Boolean {
            val trashDir = File(trashRootPath, TRASH_DIR_NAME)
            if (trashDir.exists()) {
                val children = trashDir.listFiles() ?: emptyArray()
                for (child in children) {
                    if (child.name == TRASH_INDEX_NAME) continue
                    deleteRecursivelySafe(child)
                }
            }
            saveTrashRecords(trashRootPath, emptyList())
            return true
        }

        fun deleteRecursivelySafe(target: File): Boolean {
            if (!target.exists()) return true
            val isSymlink = runCatching { Files.isSymbolicLink(target.toPath()) }.getOrDefault(false)
            if (!isSymlink && target.isDirectory) {
                val children = target.listFiles() ?: emptyArray()
                for (child in children) {
                    deleteRecursivelySafe(child)
                }
            }
            return target.delete()
        }
    }

    private val worker = Executors.newSingleThreadExecutor()
    private val running = AtomicBoolean(false)
    @Volatile
    private var activeJobId: String? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_CANCEL_JOB -> {
                val jid = intent.getStringExtra(EXTRA_JOB_ID) ?: activeJobId
                if (jid != null) cancel(jid)
                return START_NOT_STICKY
            }
            ACTION_TOGGLE_PAUSE -> {
                val jid = intent.getStringExtra(EXTRA_JOB_ID) ?: activeJobId
                if (jid != null) {
                    val ctrl = controls[jid]
                    if (ctrl != null) {
                        val next = !ctrl.paused.get()
                        ctrl.paused.set(next)
                    }
                }
                return START_NOT_STICKY
            }
        }

        startForegroundCompat(buildNotification("Preparing file operation...", 0, false, ""))

        if (running.compareAndSet(false, true)) {
            worker.execute {
                try {
                    while (true) {
                        val nextSpec = synchronized(queueLock) {
                            if (jobQueue.isEmpty()) null else jobQueue.removeFirst()
                        } ?: break
                        activeJobId = nextSpec.jobId
                        executeJob(nextSpec)
                    }
                } finally {
                    activeJobId = null
                    running.set(false)
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf()
                }
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        worker.shutdownNow()
        super.onDestroy()
    }

    private fun executeJob(spec: FileJobSpec) {
        val ctrl = controls[spec.jobId] ?: return
        var activePolicy = spec.conflictPolicy
        var applyAll = spec.applyConflictToAll
        val trashRoot = spec.trashRootPath ?: filesDir.absolutePath

        var totalBytes = 0L
        for (srcPath in spec.sourcePaths) {
            totalBytes += estimateBytes(File(srcPath))
        }
        val totalItems = spec.sourcePaths.size.toLong()
        var processedItems = 0L
        var processedBytes = 0L

        fun updateProgress(
            state: FileJobState,
            itemName: String,
            conflictSrc: String? = null,
            conflictDst: String? = null,
            error: String? = null,
            outputPath: String? = null,
        ) {
            val pct = if (totalBytes > 0) {
                ((processedBytes * 100L) / totalBytes).toInt().coerceIn(0, 100)
            } else if (totalItems > 0) {
                ((processedItems * 100L) / totalItems).toInt().coerceIn(0, 100)
            } else {
                0
            }
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val label = when (state) {
                FileJobState.PAUSED -> "Paused: $itemName"
                FileJobState.WAITING_CONFLICT -> "Conflict: $itemName"
                FileJobState.COMPLETED -> "Done: ${spec.type.name}"
                FileJobState.CANCELLED -> "Cancelled"
                FileJobState.FAILED -> "Failed: ${error ?: itemName}"
                else -> "${spec.type.name.lowercase(Locale.US)}: $itemName"
            }
            nm.notify(
                NOTIFICATION_ID,
                buildNotification(label, pct, state == FileJobState.PAUSED, spec.jobId),
            )
            emitProgress(
                FileJobProgressEvent(
                    jobId = spec.jobId,
                    type = spec.type,
                    state = state,
                    processedItems = processedItems,
                    totalItems = totalItems,
                    processedBytes = processedBytes,
                    totalBytes = totalBytes,
                    currentItemName = itemName,
                    conflictSourcePath = conflictSrc,
                    conflictDestPath = conflictDst,
                    errorMessage = error,
                    outputPath = outputPath,
                ),
            )
        }

        fun checkPauseAndCancel(currentName: String): Boolean {
            while (ctrl.paused.get() && !ctrl.cancelled.get()) {
                updateProgress(FileJobState.PAUSED, currentName)
                Thread.sleep(160)
            }
            return ctrl.cancelled.get()
        }

        suspend fun resolveDestination(src: File, intendedDest: File): File? {
            if (!intendedDest.exists()) return intendedDest
            var chosen = activePolicy
            if (chosen == FileConflictPolicy.ASK) {
                val deferred = CompletableDeferred<Pair<FileConflictPolicy, Boolean>>()
                ctrl.conflictDecision = deferred
                updateProgress(
                    FileJobState.WAITING_CONFLICT,
                    src.name,
                    conflictSrc = src.absolutePath,
                    conflictDst = intendedDest.absolutePath,
                )
                val (picked, apply) = deferred.await()
                ctrl.conflictDecision = null
                chosen = picked
                if (apply) {
                    activePolicy = picked
                    applyAll = true
                }
            }
            return when (chosen) {
                FileConflictPolicy.SKIP -> null
                FileConflictPolicy.REPLACE -> intendedDest
                FileConflictPolicy.KEEP_BOTH, FileConflictPolicy.ASK -> uniqueDestFile(intendedDest)
            }
        }

        try {
            updateProgress(FileJobState.RUNNING, "")

            when (spec.type) {
                FileOperationType.COMPRESS_ZIP -> {
                    val outZip = File(spec.destinationPath)
                    outZip.parentFile?.mkdirs()
                    val partZip = File(outZip.parentFile, "${outZip.name}.part")
                    try {
                        ZipOutputStream(BufferedOutputStream(FileOutputStream(partZip))).use { zos ->
                            for (srcPath in spec.sourcePaths) {
                                if (checkPauseAndCancel(File(srcPath).name)) {
                                    partZip.delete()
                                    updateProgress(FileJobState.CANCELLED, "")
                                    return
                                }
                                val src = File(srcPath)
                                if (src.exists()) {
                                    addFileToZip(zos, src, src.name, ctrl) { delta, name ->
                                        processedBytes += delta
                                        updateProgress(FileJobState.RUNNING, name)
                                    }
                                }
                                processedItems++
                            }
                        }
                        if (ctrl.cancelled.get()) {
                            partZip.delete()
                            updateProgress(FileJobState.CANCELLED, "")
                            return
                        }
                        if (outZip.exists()) outZip.delete()
                        if (!partZip.renameTo(outZip)) {
                            throw IllegalStateException("Atomic finalize failed for ${outZip.name}")
                        }
                        updateProgress(FileJobState.COMPLETED, outZip.name, outputPath = outZip.absolutePath)
                    } catch (e: Exception) {
                        partZip.delete()
                        throw e
                    }
                    return
                }

                FileOperationType.EXTRACT_ZIP -> {
                    val archivePath = spec.sourcePaths.firstOrNull()
                        ?: throw IllegalArgumentException("Missing archive path")
                    val destDir = File(spec.destinationPath).apply { mkdirs() }
                    val canonicalDest = destDir.canonicalPath
                    val buf = ByteArray(32 * 1024)
                    ZipInputStream(BufferedInputStream(FileInputStream(File(archivePath)))).use { zis ->
                        var entry: ZipEntry? = zis.nextEntry
                        while (entry != null) {
                            if (checkPauseAndCancel(entry.name)) {
                                updateProgress(FileJobState.CANCELLED, entry.name)
                                return
                            }
                            val target = File(destDir, entry.name)
                            val canonicalTarget = target.canonicalPath
                            if (canonicalTarget != canonicalDest &&
                                !canonicalTarget.startsWith("$canonicalDest${File.separator}")
                            ) {
                                throw SecurityException("Blocked unsafe ZIP path traversal: ${entry.name}")
                            }
                            if (entry.isDirectory) {
                                target.mkdirs()
                            } else {
                                target.parentFile?.mkdirs()
                                val finalTarget = runBlocking { resolveDestination(target, target) }
                                if (finalTarget != null) {
                                    val part = File(finalTarget.parentFile, "${finalTarget.name}.part")
                                    try {
                                        FileOutputStream(part).use { fos ->
                                            var read = zis.read(buf)
                                            while (read != -1) {
                                                if (checkPauseAndCancel(entry.name)) {
                                                    part.delete()
                                                    updateProgress(FileJobState.CANCELLED, entry.name)
                                                    return
                                                }
                                                fos.write(buf, 0, read)
                                                processedBytes += read
                                                read = zis.read(buf)
                                            }
                                        }
                                        if (finalTarget.exists()) finalTarget.delete()
                                        if (!part.renameTo(finalTarget)) {
                                            throw IllegalStateException("Could not finalize ${finalTarget.name}")
                                        }
                                    } catch (e: Exception) {
                                        part.delete()
                                        throw e
                                    }
                                }
                            }
                            zis.closeEntry()
                            entry = zis.nextEntry
                        }
                    }
                    processedItems = totalItems
                    updateProgress(FileJobState.COMPLETED, File(archivePath).name, outputPath = destDir.absolutePath)
                    return
                }

                FileOperationType.DELETE_TO_TRASH -> {
                    val now = System.currentTimeMillis()
                    val expires = now + TRASH_RETENTION_MS
                    val trashDir = File(trashRoot, TRASH_DIR_NAME).apply { mkdirs() }
                    val existingRecords = loadTrashRecords(trashRoot).toMutableList()
                    for (srcPath in spec.sourcePaths) {
                        val src = File(srcPath)
                        if (checkPauseAndCancel(src.name)) {
                            updateProgress(FileJobState.CANCELLED, src.name)
                            return
                        }
                        if (!src.exists()) {
                            processedItems++
                            continue
                        }
                        val size = estimateBytes(src)
                        val trashId = UUID.randomUUID().toString()
                        val trashedFile = File(trashDir, "${trashId}__${src.name}")
                        val movedDirectly = src.renameTo(trashedFile)
                        if (!movedDirectly) {
                            copyEntryWithPart(src, trashedFile, ctrl, FileConflictPolicy.REPLACE) { delta, n ->
                                processedBytes += delta
                                updateProgress(FileJobState.RUNNING, n)
                            }
                            if (ctrl.cancelled.get()) {
                                deleteRecursivelySafe(trashedFile)
                                updateProgress(FileJobState.CANCELLED, src.name)
                                return
                            }
                            deleteRecursivelySafe(src)
                        } else {
                            processedBytes += size
                        }
                        existingRecords.add(
                            TrashEntryRecord(
                                id = trashId,
                                originalPath = src.absolutePath,
                                trashedPath = trashedFile.absolutePath,
                                name = src.name,
                                isDirectory = trashedFile.isDirectory,
                                sizeBytes = size,
                                deletedAtMs = now,
                                expiresAtMs = expires,
                            ),
                        )
                        processedItems++
                        updateProgress(FileJobState.RUNNING, src.name)
                    }
                    saveTrashRecords(trashRoot, existingRecords)
                    updateProgress(FileJobState.COMPLETED, "${spec.sourcePaths.size} item(s)")
                    return
                }

                FileOperationType.RESTORE_FROM_TRASH -> {
                    val existingRecords = loadTrashRecords(trashRoot).toMutableList()
                    val targetIds = spec.sourcePaths.toSet()
                    val remaining = mutableListOf<TrashEntryRecord>()
                    for (rec in existingRecords) {
                        if (!targetIds.contains(rec.id) && !targetIds.contains(rec.trashedPath)) {
                            remaining.add(rec)
                            continue
                        }
                        val trashed = File(rec.trashedPath)
                        if (!trashed.exists()) continue
                        val orig = File(rec.originalPath)
                        orig.parentFile?.mkdirs()
                        val resolved = runBlocking { resolveDestination(trashed, orig) } ?: continue
                        val restored = trashed.renameTo(resolved)
                        if (!restored) {
                            copyEntryWithPart(trashed, resolved, ctrl, FileConflictPolicy.REPLACE) { delta, n ->
                                processedBytes += delta
                                updateProgress(FileJobState.RUNNING, n)
                            }
                            deleteRecursivelySafe(trashed)
                        }
                        processedItems++
                        updateProgress(FileJobState.RUNNING, rec.name)
                    }
                    saveTrashRecords(trashRoot, remaining)
                    updateProgress(FileJobState.COMPLETED, "Restored")
                    return
                }

                FileOperationType.DELETE_PERMANENT -> {
                    for (srcPath in spec.sourcePaths) {
                        val src = File(srcPath)
                        if (checkPauseAndCancel(src.name)) {
                            updateProgress(FileJobState.CANCELLED, src.name)
                            return
                        }
                        if (src.exists()) {
                            deleteRecursivelySafe(src)
                        }
                        processedItems++
                        updateProgress(FileJobState.RUNNING, src.name)
                    }
                    updateProgress(FileJobState.COMPLETED, "Deleted permanently")
                    return
                }

                FileOperationType.BATCH_RENAME -> {
                    val pattern = spec.renamePattern ?: "file_{n}"
                    spec.sourcePaths.forEachIndexed { idx, srcPath ->
                        val src = File(srcPath)
                        if (checkPauseAndCancel(src.name)) {
                            updateProgress(FileJobState.CANCELLED, src.name)
                            return
                        }
                        if (src.exists()) {
                            val base = src.nameWithoutExtension
                            val ext = src.extension
                            var rendered = pattern
                                .replace("{n}", (idx + 1).toString())
                                .replace("{name}", base)
                            if (ext.isNotEmpty() && !rendered.contains('.')) {
                                rendered = "$rendered.$ext"
                            }
                            val target = uniqueDestFile(File(src.parentFile, rendered))
                            src.renameTo(target)
                        }
                        processedItems++
                        updateProgress(FileJobState.RUNNING, src.name)
                    }
                    updateProgress(FileJobState.COMPLETED, "Renamed ${spec.sourcePaths.size} item(s)")
                    return
                }

                FileOperationType.COPY, FileOperationType.MOVE -> {
                    val destDir = File(spec.destinationPath)
                    if (!destDir.exists()) destDir.mkdirs()
                    val canonicalDestDir = runCatching { destDir.canonicalPath }.getOrDefault(destDir.absolutePath)

                    for (srcPath in spec.sourcePaths) {
                        val src = File(srcPath)
                        if (checkPauseAndCancel(src.name)) {
                            updateProgress(FileJobState.CANCELLED, src.name)
                            return
                        }
                        if (!src.exists()) {
                            processedItems++
                            continue
                        }
                        val canonicalSrc = runCatching { src.canonicalPath }.getOrDefault(src.absolutePath)
                        // Guard against copying/moving folder into itself or its descendant, or redundant same-folder move
                        if (src.isDirectory &&
                            (canonicalDestDir == canonicalSrc ||
                                canonicalDestDir.startsWith("$canonicalSrc${File.separator}"))
                        ) {
                            throw IllegalArgumentException(
                                "Cannot ${spec.type.name.lowercase(Locale.US)} '${src.name}' into itself or its subfolder.",
                            )
                        }
                        val intendedDest = File(destDir, src.name)
                        if (spec.type == FileOperationType.MOVE &&
                            canonicalDestDir == (runCatching { src.parentFile?.canonicalPath }.getOrNull() ?: "")
                        ) {
                            throw IllegalArgumentException("Source and destination folders are the same.")
                        }

                        val resolved = runBlocking { resolveDestination(src, intendedDest) }
                        if (resolved == null) {
                            processedItems++
                            continue
                        }

                        if (spec.type == FileOperationType.MOVE && !resolved.exists() && src.renameTo(resolved)) {
                            processedBytes += estimateBytes(resolved)
                        } else {
                            copyEntryWithPart(
                                src = src,
                                dst = resolved,
                                ctrl = ctrl,
                                policy = FileConflictPolicy.REPLACE,
                            ) { delta, name ->
                                while (ctrl.paused.get() && !ctrl.cancelled.get()) {
                                    updateProgress(FileJobState.PAUSED, name)
                                    Thread.sleep(160)
                                }
                                processedBytes += delta
                                updateProgress(FileJobState.RUNNING, name)
                            }
                            if (ctrl.cancelled.get()) {
                                updateProgress(FileJobState.CANCELLED, src.name)
                                return
                            }
                            if (spec.type == FileOperationType.MOVE) {
                                deleteRecursivelySafe(src)
                            }
                        }
                        processedItems++
                        updateProgress(FileJobState.RUNNING, src.name)
                    }
                    updateProgress(FileJobState.COMPLETED, "${spec.sourcePaths.size} item(s)", outputPath = destDir.absolutePath)
                }
            }
        } catch (e: Exception) {
            updateProgress(FileJobState.FAILED, "", error = e.message ?: "File operation failed")
        } finally {
            controls.remove(spec.jobId)
        }
    }

    private fun estimateBytes(file: File): Long {
        if (!file.exists()) return 0L
        if (runCatching { Files.isSymbolicLink(file.toPath()) }.getOrDefault(false)) return 0L
        if (file.isFile) return file.length()
        var sum = 0L
        val children = file.listFiles() ?: return 0L
        for (c in children) {
            sum += estimateBytes(c)
        }
        return sum
    }

    private fun uniqueDestFile(candidate: File): File {
        if (!candidate.exists()) return candidate
        val parent = candidate.parentFile
        val base = candidate.nameWithoutExtension
        val ext = candidate.extension
        var idx = 1
        while (true) {
            val nextName = if (ext.isEmpty()) "$base ($idx)" else "$base ($idx).$ext"
            val next = File(parent, nextName)
            if (!next.exists()) return next
            idx++
        }
    }

    private fun copyEntryWithPart(
        src: File,
        dst: File,
        ctrl: JobControl,
        policy: FileConflictPolicy,
        onBytes: (Long, String) -> Unit,
    ) {
        if (ctrl.cancelled.get()) return
        val isSymlink = runCatching { Files.isSymbolicLink(src.toPath()) }.getOrDefault(false)
        if (isSymlink) return
        if (src.isDirectory) {
            dst.mkdirs()
            val children = src.listFiles() ?: emptyArray()
            for (c in children) {
                if (ctrl.cancelled.get()) return
                copyEntryWithPart(c, File(dst, c.name), ctrl, policy, onBytes)
            }
            return
        }
        dst.parentFile?.mkdirs()
        val part = File(dst.parentFile, "${dst.name}.nexora.part")
        val buf = ByteArray(64 * 1024)
        try {
            FileInputStream(src).use { fis ->
                FileOutputStream(part).use { fos ->
                    var n = fis.read(buf)
                    while (n != -1) {
                        if (ctrl.cancelled.get()) {
                            part.delete()
                            return
                        }
                        fos.write(buf, 0, n)
                        onBytes(n.toLong(), src.name)
                        n = fis.read(buf)
                    }
                    fos.fd.sync()
                }
            }
            if (dst.exists() && policy == FileConflictPolicy.REPLACE) {
                dst.delete()
            }
            if (!part.renameTo(dst)) {
                throw IllegalStateException("Failed atomic commit for ${dst.name}")
            }
        } catch (e: Exception) {
            part.delete()
            throw e
        }
    }

    private fun addFileToZip(
        zos: ZipOutputStream,
        file: File,
        entryName: String,
        ctrl: JobControl,
        onBytes: (Long, String) -> Unit,
    ) {
        if (ctrl.cancelled.get()) return
        if (runCatching { Files.isSymbolicLink(file.toPath()) }.getOrDefault(false)) return
        if (file.isDirectory) {
            val dirEntry = if (entryName.endsWith("/")) entryName else "$entryName/"
            zos.putNextEntry(ZipEntry(dirEntry))
            zos.closeEntry()
            val children = file.listFiles() ?: emptyArray()
            for (c in children) {
                addFileToZip(zos, c, "$dirEntry${c.name}", ctrl, onBytes)
            }
        } else {
            zos.putNextEntry(ZipEntry(entryName))
            val buf = ByteArray(32 * 1024)
            FileInputStream(file).use { fis ->
                var n = fis.read(buf)
                while (n != -1) {
                    if (ctrl.cancelled.get()) break
                    zos.write(buf, 0, n)
                    onBytes(n.toLong(), file.name)
                    n = fis.read(buf)
                }
            }
            zos.closeEntry()
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID,
                "File Operations",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Background copy, move, archive, and trash progress"
            }
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(ch)
        }
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun buildNotification(
        statusText: String,
        progressPct: Int,
        paused: Boolean,
        jobId: String,
    ): Notification {
        val cancelIntent = PendingIntent.getService(
            this,
            101,
            Intent(this, NexoraFileJobService::class.java).apply {
                action = ACTION_CANCEL_JOB
                putExtra(EXTRA_JOB_ID, jobId)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val toggleIntent = PendingIntent.getService(
            this,
            102,
            Intent(this, NexoraFileJobService::class.java).apply {
                action = ACTION_TOGGLE_PAUSE
                putExtra(EXTRA_JOB_ID, jobId)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("NEXORA File Manager")
            .setContentText(statusText)
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setProgress(100, progressPct, progressPct == 0)
            .addAction(0, if (paused) "Resume" else "Pause", toggleIntent)
            .addAction(0, "Cancel", cancelIntent)
            .build()
    }
}
