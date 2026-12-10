package com.nexora.app

import android.app.Activity
import android.app.WallpaperManager
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.pdf.PdfRenderer
import android.media.ExifInterface
import android.media.MediaMetadataRetriever
import android.media.ThumbnailUtils
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.os.StatFs
import android.os.storage.StorageManager
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.nio.file.Files
import java.security.MessageDigest
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.zip.ZipFile
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Native Kotlin implementation of Pigeon `FileServiceHostApi`.
 * All disk walking, search, hashing, archive inspection, thumbnails, and storage
 * analysis run off the main thread; heavy file mutations delegate to `NexoraFileJobService`.
 */
class NexoraFileServicePlugin(private val activity: Activity) : FileServiceHostApi {

    private val executor = Executors.newFixedThreadPool(3)
    private val fileDispatcher: CoroutineDispatcher = executor.asCoroutineDispatcher()
    private val activeSearches = ConcurrentHashMap<String, AtomicBoolean>()
    private val activeAnalyzes = ConcurrentHashMap<String, AtomicBoolean>()
    private val sizeTasks = ConcurrentHashMap<String, AtomicBoolean>()
    private var flutterApi: FileServiceFlutterApi? = null

    fun register(messenger: BinaryMessenger) {
        FileServiceHostApi.setUp(messenger, this)
        val push = FileServiceFlutterApi(messenger)
        flutterApi = push
        NexoraFileJobService.progressListener = { evt ->
            CoroutineScope(Dispatchers.Main).launch {
                runCatching { push.onJobProgress(evt) }
            }
        }
    }

    fun dispose() {
        NexoraFileJobService.progressListener = null
        activeSearches.values.forEach { it.set(true) }
        activeAnalyzes.values.forEach { it.set(true) }
        executor.shutdownNow()
    }

    override suspend fun getHomeSnapshot(includeCategoryCounts: Boolean): StorageHomeSnapshot {
        return withContext(fileDispatcher) {
            val extRoot = Environment.getExternalStorageDirectory()
            val volumes = collectStorageVolumes(extRoot)

            val downloads = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
                ?.absolutePath
            val dcim = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DCIM)
                ?.absolutePath
            val documents = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS)
                ?.absolutePath
            val pictures = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES)
                ?.absolutePath

            val waModern = File(extRoot, "Android/media/com.whatsapp/WhatsApp/Media")
            val waLegacy = File(extRoot, "WhatsApp/Media")
            val waPath = when {
                waModern.exists() -> waModern.absolutePath
                waLegacy.exists() -> waLegacy.absolutePath
                else -> null
            }

            val tgModern = File(extRoot, "Android/media/org.telegram.messenger/Telegram")
            val tgLegacy = File(extRoot, "Telegram")
            val tgPath = when {
                tgModern.exists() -> tgModern.absolutePath
                tgLegacy.exists() -> tgLegacy.absolutePath
                else -> null
            }

            val counts = mutableMapOf<String, Long>()
            val sizes = mutableMapOf<String, Long>()
            if (includeCategoryCounts) {
                queryMediaStoreCategories(null, Int.MAX_VALUE, counts, sizes)
            }

            StorageHomeSnapshot(
                volumes = volumes,
                internalRoot = extRoot.absolutePath,
                downloadsDir = downloads,
                dcimDir = dcim,
                documentsDir = documents,
                picturesDir = pictures,
                whatsappMediaDir = waPath,
                telegramMediaDir = tgPath,
                categoryCounts = counts,
                categorySizes = sizes,
            )
        }
    }

    private fun collectStorageVolumes(primaryRoot: File): List<StorageVolumeInfo> {
        val result = mutableListOf<StorageVolumeInfo>()
        val sm = activity.getSystemService(Activity.STORAGE_SERVICE) as? StorageManager
        val persistedSaf = activity.contentResolver.persistedUriPermissions
            .filter { it.isReadPermission }
            .map { it.uri.toString() }

        if (sm != null) {
            for ((idx, vol) in sm.storageVolumes.withIndex()) {
                val volDir: File? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    vol.directory
                } else {
                    runCatching {
                        val method = vol.javaClass.getMethod("getPathFile")
                        method.invoke(vol) as? File
                    }.getOrNull()
                }
                if (volDir != null && volDir.exists()) {
                    val stat = runCatching { StatFs(volDir.path) }.getOrNull()
                    val total = stat?.totalBytes ?: 0L
                    val free = stat?.availableBytes ?: 0L
                    val used = (total - free).coerceAtLeast(0L)
                    val label = vol.getDescription(activity)
                        ?: if (vol.isRemovable) "SD / USB Storage" else "Internal Storage"
                    val matchingSaf = persistedSaf.firstOrNull { uri ->
                        val uuid = vol.uuid
                        uuid != null && uri.contains(uuid, ignoreCase = true)
                    }
                    result.add(
                        StorageVolumeInfo(
                            id = vol.uuid ?: "vol_$idx",
                            label = label,
                            rootPath = volDir.absolutePath,
                            safTreeUri = matchingSaf,
                            totalBytes = total,
                            freeBytes = free,
                            usedBytes = used,
                            isRemovable = vol.isRemovable,
                            isWritable = volDir.canWrite() || matchingSaf != null,
                        ),
                    )
                }
            }
        }

        if (result.isEmpty()) {
            val stat = runCatching { StatFs(primaryRoot.path) }.getOrNull()
            val total = stat?.totalBytes ?: 0L
            val free = stat?.availableBytes ?: 0L
            result.add(
                StorageVolumeInfo(
                    id = "primary",
                    label = "Internal Storage",
                    rootPath = primaryRoot.absolutePath,
                    safTreeUri = persistedSaf.firstOrNull(),
                    totalBytes = total,
                    freeBytes = free,
                    usedBytes = (total - free).coerceAtLeast(0L),
                    isRemovable = false,
                    isWritable = primaryRoot.canWrite(),
                ),
            )
        }
        return result
    }

    override suspend fun listDirectoryChunk(request: DirectoryPageRequest): DirectoryPageResult {
        return withContext(fileDispatcher) {
            if (!request.safTreeUri.isNullOrBlank()) {
                return@withContext listSafDirectoryPaged(request)
            }

            val dir = File(request.path)
            val normPath = dir.absolutePath.replace('\\', '/')
            val isAndroidScopedRestricted = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
                (normPath.endsWith("/Android/data") ||
                    normPath.endsWith("/Android/obb") ||
                    normPath.contains("/Android/data/") ||
                    normPath.contains("/Android/obb/"))

            val hasBroadAccess = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                Environment.isExternalStorageManager()
            } else {
                true
            }

            val children = runCatching { dir.listFiles() }.getOrNull()
            if (children == null) {
                val reason = if (isAndroidScopedRestricted) {
                    "Android 11+ restricts direct access to Android/data and Android/obb. Use SAF folder grant or the owning app."
                } else if (!hasBroadAccess && !dir.canRead()) {
                    "Storage permission needed to browse this folder."
                } else {
                    "Unable to read folder (protected or unavailable)."
                }
                return@withContext DirectoryPageResult(
                    entries = emptyList(),
                    totalCount = 0,
                    hasMore = false,
                    isRestricted = isAndroidScopedRestricted || !dir.canRead(),
                    restrictionReason = reason,
                    nextOffset = 0,
                    permissionMissing = !hasBroadAccess && !isAndroidScopedRestricted,
                )
            }

            if (isAndroidScopedRestricted && children.isEmpty() && !hasBroadAccess) {
                return@withContext DirectoryPageResult(
                    entries = emptyList(),
                    totalCount = 0,
                    hasMore = false,
                    isRestricted = true,
                    restrictionReason = "Scoped storage hides third-party app subfolders inside Android/data and Android/obb.",
                    nextOffset = 0,
                    permissionMissing = false,
                )
            }

            val mapped = ArrayList<NativeFileEntry>(children.size)
            for (f in children) {
                val name = f.name
                val hidden = name.startsWith(".") || f.isHidden
                if (!request.showHidden && hidden) continue
                val entry = toNativeEntry(f)
                if (request.filterKind != null && entry.kind != request.filterKind) continue
                mapped.add(entry)
            }

            sortEntries(mapped, request.sortBy, request.ascending, request.foldersFirst)

            val total = mapped.size
            val safeOffset = request.offset.toInt().coerceIn(0, total)
            val safeLimit = request.limit.toInt().coerceIn(1, 500)
            val end = min(total, safeOffset + safeLimit)
            val slice = mapped.subList(safeOffset, end)

            DirectoryPageResult(
                entries = slice,
                totalCount = total.toLong(),
                hasMore = end < total,
                isRestricted = isAndroidScopedRestricted,
                restrictionReason = if (isAndroidScopedRestricted) {
                    "Android 11+ restricts access to third-party app folders here."
                } else {
                    null
                },
                nextOffset = end.toLong(),
                permissionMissing = false,
            )
        }
    }

    private fun listSafDirectoryPaged(request: DirectoryPageRequest): DirectoryPageResult {
        val treeUri = Uri.parse(request.safTreeUri)
        val parentId = request.safDocId ?: DocumentsContract.getTreeDocumentId(treeUri)
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentId)
        val proj = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        val all = mutableListOf<NativeFileEntry>()
        runCatching {
            activity.contentResolver.query(childrenUri, proj, null, null, null)?.use { c ->
                val idCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                val nameCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                val mimeCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_MIME_TYPE)
                val sizeCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_SIZE)
                val modCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_LAST_MODIFIED)

                while (c.moveToNext()) {
                    val docId = c.getString(idCol)
                    val name = c.getString(nameCol) ?: docId
                    val hidden = name.startsWith(".")
                    if (!request.showHidden && hidden) continue
                    val mime = c.getString(mimeCol) ?: ""
                    val isDir = mime == DocumentsContract.Document.MIME_TYPE_DIR
                    val ext = if (isDir) "" else name.substringAfterLast('.', "").lowercase(Locale.US)
                    val kind = classifyKind(isDir, ext, mime)
                    if (request.filterKind != null && kind != request.filterKind) continue
                    val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId).toString()
                    all.add(
                        NativeFileEntry(
                            path = docUri,
                            name = name,
                            extension = ext,
                            isDirectory = isDir,
                            isHidden = hidden,
                            isSymlink = false,
                            isRestricted = false,
                            sizeBytes = c.getLong(sizeCol),
                            modifiedMs = c.getLong(modCol),
                            mimeType = if (isDir) "inode/directory" else mime,
                            kind = kind,
                            childCount = null,
                            safUri = docUri,
                            safDocId = docId,
                        ),
                    )
                }
            }
        }
        sortEntries(all, request.sortBy, request.ascending, request.foldersFirst)
        val total = all.size
        val off = request.offset.toInt().coerceIn(0, total)
        val end = min(total, off + request.limit.toInt().coerceIn(1, 500))
        return DirectoryPageResult(
            entries = all.subList(off, end),
            totalCount = total.toLong(),
            hasMore = end < total,
            isRestricted = false,
            restrictionReason = null,
            nextOffset = end.toLong(),
            permissionMissing = false,
        )
    }

    override suspend fun listCategoryItems(categoryKey: String, limit: Long): List<NativeFileEntry> {
        return withContext(fileDispatcher) {
            val counts = mutableMapOf<String, Long>()
            val sizes = mutableMapOf<String, Long>()
            queryMediaStoreCategories(categoryKey, limit.toInt().coerceIn(1, 1000), counts, sizes)
        }
    }

    private fun queryMediaStoreCategories(
        categoryFilter: String?,
        limit: Int,
        counts: MutableMap<String, Long>,
        sizes: MutableMap<String, Long>,
    ): List<NativeFileEntry> {
        val cats = listOf("images", "videos", "audio", "documents", "downloads", "apks", "archives", "recent", "large")
        for (c in cats) {
            counts.putIfAbsent(c, 0L)
            sizes.putIfAbsent(c, 0L)
        }
        val items = mutableListOf<NativeFileEntry>()
        val filesUri = MediaStore.Files.getContentUri("external")
        val proj = arrayOf(
            MediaStore.Files.FileColumns._ID,
            MediaStore.Files.FileColumns.DISPLAY_NAME,
            MediaStore.Files.FileColumns.DATA,
            MediaStore.Files.FileColumns.MIME_TYPE,
            MediaStore.Files.FileColumns.SIZE,
            MediaStore.Files.FileColumns.DATE_MODIFIED,
            MediaStore.Files.FileColumns.MEDIA_TYPE,
        )
        val sevenDaysAgoSec = (System.currentTimeMillis() / 1000L) - (7L * 24L * 3600L)
        val largeThreshold = 50L * 1024L * 1024L
        val docExts = setOf("pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "csv", "md", "rtf", "odt")
        val arcExts = setOf("zip", "rar", "7z", "tar", "gz", "bz2", "xz")
        val imgExts = setOf("jpg", "jpeg", "png", "webp", "gif", "bmp", "heic")
        val vidExts = setOf("mp4", "mkv", "webm", "avi", "mov", "3gp")
        val audExts = setOf("mp3", "aac", "wav", "flac", "ogg", "m4a", "opus")

        runCatching {
            activity.contentResolver.query(
                filesUri,
                proj,
                "${MediaStore.Files.FileColumns.SIZE} > 0",
                null,
                "${MediaStore.Files.FileColumns.DATE_MODIFIED} DESC",
            )?.use { c ->
                val idCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
                val nameCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DISPLAY_NAME)
                val dataCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATA)
                val mimeCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MIME_TYPE)
                val sizeCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.SIZE)
                val modCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_MODIFIED)
                val typeCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MEDIA_TYPE)

                var scanned = 0
                while (c.moveToNext() && scanned < 12000) {
                    scanned++
                    val id = c.getLong(idCol)
                    val path = c.getString(dataCol) ?: ""
                    val name = c.getString(nameCol) ?: File(path).name
                    val mime = c.getString(mimeCol) ?: ""
                    val size = c.getLong(sizeCol)
                    val modSec = c.getLong(modCol)
                    val mediaType = c.getInt(typeCol)
                    val ext = name.substringAfterLast('.', "").lowercase(Locale.US)

                    val matched = mutableListOf<String>()
                    when {
                        mediaType == MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE || imgExts.contains(ext) ->
                            matched.add("images")
                        mediaType == MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO || vidExts.contains(ext) ->
                            matched.add("videos")
                        mediaType == MediaStore.Files.FileColumns.MEDIA_TYPE_AUDIO || audExts.contains(ext) ->
                            matched.add("audio")
                    }
                    if (docExts.contains(ext)) matched.add("documents")
                    if (ext == "apk") matched.add("apks")
                    if (arcExts.contains(ext)) matched.add("archives")
                    if (path.contains("/Download/", true) || path.contains("/Downloads/", true)) {
                        matched.add("downloads")
                    }
                    if (modSec >= sevenDaysAgoSec) matched.add("recent")
                    if (size >= largeThreshold) matched.add("large")

                    for (cat in matched) {
                        counts[cat] = (counts[cat] ?: 0L) + 1L
                        sizes[cat] = (sizes[cat] ?: 0L) + size
                    }

                    if (categoryFilter != null && matched.contains(categoryFilter) && items.size < limit) {
                        val contentUri = Uri.withAppendedPath(filesUri, id.toString()).toString()
                        items.add(
                            NativeFileEntry(
                                path = if (path.isNotBlank()) path else contentUri,
                                name = name,
                                extension = ext,
                                isDirectory = false,
                                isHidden = name.startsWith("."),
                                isSymlink = false,
                                isRestricted = false,
                                sizeBytes = size,
                                modifiedMs = modSec * 1000L,
                                mimeType = mime.ifBlank { mimeForExt(ext) },
                                kind = classifyKind(false, ext, mime),
                                childCount = null,
                                safUri = contentUri,
                                safDocId = null,
                            ),
                        )
                    }
                }
            }
        }
        return items
    }

    override suspend fun searchFiles(request: FileSearchRequest): FileSearchResult {
        val cancelFlag = AtomicBoolean(false)
        activeSearches[request.searchId] = cancelFlag
        return withContext(fileDispatcher) {
            try {
                val root = File(request.rootPath)
                val needle = request.query.trim().lowercase(Locale.US)
                val matches = mutableListOf<NativeFileEntry>()
                var scanned = 0L
                val maxMatches = 400
                var lastPushMs = System.currentTimeMillis()
                val queue = ArrayDeque<File>()
                if (root.exists()) queue.addLast(root)

                while (queue.isNotEmpty()) {
                    if (cancelFlag.get()) {
                        return@withContext FileSearchResult(request.searchId, matches, scanned, cancelled = true, truncated = false)
                    }
                    val dir = queue.removeFirst()
                    val children = runCatching { dir.listFiles() }.getOrNull() ?: continue
                    for (child in children) {
                        if (cancelFlag.get()) {
                            return@withContext FileSearchResult(request.searchId, matches, scanned, cancelled = true, truncated = false)
                        }
                        scanned++
                        val name = child.name
                        val hidden = name.startsWith(".") || child.isHidden
                        if (!request.includeHidden && hidden) continue
                        val symlink = runCatching { Files.isSymbolicLink(child.toPath()) }.getOrDefault(false)
                        if (child.isDirectory && !symlink && !name.equals(".nexora_trash", true)) {
                            queue.addLast(child)
                        }

                        val entry = toNativeEntry(child)
                        val nameOk = needle.isEmpty() || name.lowercase(Locale.US).contains(needle)
                        val kindOk = request.filterKind == null || entry.kind == request.filterKind
                        val minOk = request.minSizeBytes <= 0 || entry.sizeBytes >= request.minSizeBytes
                        val maxOk = request.maxSizeBytes <= 0 || entry.sizeBytes <= request.maxSizeBytes
                        val dateOk = request.modifiedAfterMs <= 0 || entry.modifiedMs >= request.modifiedAfterMs

                        if (nameOk && kindOk && minOk && maxOk && dateOk) {
                            matches.add(entry)
                            if (matches.size >= maxMatches) {
                                return@withContext FileSearchResult(request.searchId, matches, scanned, cancelled = false, truncated = true)
                            }
                        }

                        val now = System.currentTimeMillis()
                        if (now - lastPushMs > 240L) {
                            lastPushMs = now
                            val snapshotMatches = matches.toList()
                            val countCopy = scanned
                            CoroutineScope(Dispatchers.Main).launch {
                                runCatching {
                                    flutterApi?.onSearchProgress(request.searchId, countCopy, snapshotMatches)
                                }
                            }
                        }
                    }
                }
                FileSearchResult(request.searchId, matches, scanned, cancelled = false, truncated = false)
            } finally {
                activeSearches.remove(request.searchId)
            }
        }
    }

    override fun cancelSearch(searchId: String) {
        activeSearches[searchId]?.set(true)
    }

    override suspend fun getRecursiveFolderSize(path: String, taskId: String?): Long {
        val flag = if (taskId != null) AtomicBoolean(false).also { sizeTasks[taskId] = it } else null
        return withContext(fileDispatcher) {
            try {
                val stats = computeFolderStats(File(path), flag)
                stats.first
            } finally {
                if (taskId != null) sizeTasks.remove(taskId)
            }
        }
    }

    override suspend fun getProperties(
        path: String,
        computeExif: Boolean,
        computeRecursiveSize: Boolean,
    ): FilePropertiesInfo {
        return withContext(fileDispatcher) {
            val f = File(path)
            val isDir = f.isDirectory
            val symlink = runCatching { Files.isSymbolicLink(f.toPath()) }.getOrDefault(false)
            val readable = f.canRead()
            val writable = f.canWrite()
            val permStr = buildString {
                append(if (symlink) 'l' else if (isDir) 'd' else '-')
                append(if (readable) 'r' else '-')
                append(if (writable) 'w' else '-')
                append(if (f.canExecute()) 'x' else '-')
            }

            val ext = f.extension.lowercase(Locale.US)
            val mime = if (isDir) "inode/directory" else mimeForExt(ext)
            var size = if (isDir) 0L else f.length()
            var fileCount = if (isDir) 0L else 1L
            var folderCount = 0L

            if (isDir && computeRecursiveSize) {
                val (bytes, files, dirs) = computeFolderStats(f, null)
                size = bytes
                fileCount = files
                folderCount = dirs
            }

            var imgW: Long? = null
            var imgH: Long? = null
            var exifSummary: String? = null
            if (!isDir && classifyKind(false, ext, mime) == FileEntryKind.IMAGE && readable) {
                runCatching {
                    val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                    BitmapFactory.decodeFile(f.absolutePath, opts)
                    if (opts.outWidth > 0 && opts.outHeight > 0) {
                        imgW = opts.outWidth.toLong()
                        imgH = opts.outHeight.toLong()
                    }
                    if (computeExif) {
                        val exif = ExifInterface(f.absolutePath)
                        val make = exif.getAttribute(ExifInterface.TAG_MAKE)
                        val model = exif.getAttribute(ExifInterface.TAG_MODEL)
                        val taken = exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
                        val iso = exif.getAttribute(ExifInterface.TAG_ISO_SPEED_RATINGS)
                        val parts = listOfNotNull(
                            listOfNotNull(make, model).joinToString(" ").takeIf { it.isNotBlank() },
                            taken?.let { "Taken: $it" },
                            iso?.let { "ISO $it" },
                        )
                        if (parts.isNotEmpty()) {
                            exifSummary = parts.joinToString(" • ")
                        }
                    }
                }
            }

            FilePropertiesInfo(
                path = f.absolutePath,
                name = f.name,
                isDirectory = isDir,
                isSymlink = symlink,
                isReadable = readable,
                isWritable = writable,
                mimeType = mime,
                permissionsString = permStr,
                totalSizeBytes = size,
                fileCount = fileCount,
                folderCount = folderCount,
                modifiedMs = f.lastModified(),
                imageWidth = imgW,
                imageHeight = imgH,
                exifSummary = exifSummary,
            )
        }
    }

    override suspend fun computeChecksums(path: String): ChecksumResult {
        return withContext(fileDispatcher) {
            val md5 = MessageDigest.getInstance("MD5")
            val sha256 = MessageDigest.getInstance("SHA-256")
            val f = File(path)
            if (f.exists() && f.isFile) {
                val buf = ByteArray(64 * 1024)
                FileInputStream(f).use { fis ->
                    var n = fis.read(buf)
                    while (n != -1) {
                        md5.update(buf, 0, n)
                        sha256.update(buf, 0, n)
                        n = fis.read(buf)
                    }
                }
            }
            ChecksumResult(
                path = path,
                md5Hex = md5.digest().joinToString("") { "%02x".format(it) },
                sha256Hex = sha256.digest().joinToString("") { "%02x".format(it) },
            )
        }
    }

    override suspend fun loadFileThumbnail(path: String, maxSizePx: Long): FileThumbnailResult {
        return withContext(fileDispatcher) {
            val targetPx = maxSizePx.toInt().coerceIn(48, 360)
            try {
                val ext = path.substringAfterLast('.', "").lowercase(Locale.US)
                val kind = classifyKind(false, ext, mimeForExt(ext))
                val bmp: Bitmap? = when (kind) {
                    FileEntryKind.IMAGE -> decodeImageThumb(path, targetPx)
                    FileEntryKind.VIDEO -> decodeVideoThumb(path, targetPx)
                    FileEntryKind.PDF -> decodePdfThumb(path, targetPx)
                    FileEntryKind.APK -> decodeApkIcon(path, targetPx)
                    else -> null
                }
                if (bmp == null) {
                    return@withContext FileThumbnailResult(bytes = null, error = null)
                }
                val out = ByteArrayOutputStream()
                val fmt = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    Bitmap.CompressFormat.WEBP_LOSSY
                } else {
                    @Suppress("DEPRECATION")
                    Bitmap.CompressFormat.WEBP
                }
                bmp.compress(fmt, 80, out)
                bmp.recycle()
                FileThumbnailResult(bytes = out.toByteArray(), error = null)
            } catch (e: Exception) {
                FileThumbnailResult(bytes = null, error = e.message)
            }
        }
    }

    override suspend fun enqueueJob(spec: FileJobSpec): String {
        NexoraFileJobService.enqueue(activity.applicationContext, spec)
        return spec.jobId
    }

    override fun pauseOrResumeJob(jobId: String, pause: Boolean) {
        NexoraFileJobService.pauseOrResume(jobId, pause)
    }

    override fun cancelJob(jobId: String) {
        NexoraFileJobService.cancel(jobId)
    }

    override fun resolveConflict(jobId: String, policy: FileConflictPolicy, applyToAll: Boolean) {
        NexoraFileJobService.resolveConflict(jobId, policy, applyToAll)
    }

    override suspend fun listTrash(trashRootPath: String): List<TrashEntryRecord> {
        return withContext(fileDispatcher) {
            NexoraFileJobService.loadTrashRecords(trashRootPath)
        }
    }

    override suspend fun purgeExpiredTrash(trashRootPath: String, nowMs: Long): Long {
        return withContext(fileDispatcher) {
            NexoraFileJobService.purgeExpired(trashRootPath, nowMs).toLong()
        }
    }

    override suspend fun emptyTrash(trashRootPath: String): Boolean {
        return withContext(fileDispatcher) {
            NexoraFileJobService.emptyAllTrash(trashRootPath)
        }
    }

    override suspend fun createDirectory(parentPath: String, name: String): Boolean {
        return withContext(fileDispatcher) {
            val safe = sanitizeChildName(name) ?: return@withContext false
            val target = File(parentPath, safe)
            !target.exists() && target.mkdirs()
        }
    }

    override suspend fun createEmptyFile(parentPath: String, name: String): Boolean {
        return withContext(fileDispatcher) {
            val safe = sanitizeChildName(name) ?: return@withContext false
            val target = File(parentPath, safe)
            target.parentFile?.mkdirs()
            !target.exists() && target.createNewFile()
        }
    }

    override suspend fun renameSingle(sourcePath: String, newName: String): Boolean {
        return withContext(fileDispatcher) {
            val safe = sanitizeChildName(newName) ?: return@withContext false
            val src = File(sourcePath)
            val dst = File(src.parentFile, safe)
            src.exists() && !dst.exists() && src.renameTo(dst)
        }
    }

    override suspend fun listArchiveEntries(archivePath: String): List<ArchiveEntryInfo> {
        return withContext(fileDispatcher) {
            val list = mutableListOf<ArchiveEntryInfo>()
            ZipFile(File(archivePath)).use { zip ->
                val entries = zip.entries()
                while (entries.hasMoreElements()) {
                    val e = entries.nextElement()
                    val clean = e.name.trimEnd('/')
                    list.add(
                        ArchiveEntryInfo(
                            entryPath = e.name,
                            name = clean.substringAfterLast('/'),
                            isDirectory = e.isDirectory,
                            compressedSize = e.compressedSize.coerceAtLeast(0L),
                            uncompressedSize = e.size.coerceAtLeast(0L),
                            modifiedMs = e.time,
                        ),
                    )
                }
            }
            list
        }
    }

    override suspend fun extractArchiveEntries(
        archivePath: String,
        destDir: String,
        selectedEntries: List<String>,
    ): Long {
        return withContext(fileDispatcher) {
            val dest = File(destDir).apply { mkdirs() }
            val canonicalDest = dest.canonicalPath
            val wanted = selectedEntries.toSet()
            var extracted = 0L
            val buf = ByteArray(32 * 1024)
            ZipFile(File(archivePath)).use { zip ->
                val entries = zip.entries()
                while (entries.hasMoreElements()) {
                    val e = entries.nextElement()
                    if (wanted.isNotEmpty() && !wanted.contains(e.name)) continue
                    val out = File(dest, e.name)
                    val canonicalOut = out.canonicalPath
                    if (canonicalOut != canonicalDest &&
                        !canonicalOut.startsWith("$canonicalDest${File.separator}")
                    ) {
                        throw SecurityException("Zip-Slip traversal blocked: ${e.name}")
                    }
                    if (e.isDirectory) {
                        out.mkdirs()
                    } else {
                        out.parentFile?.mkdirs()
                        val part = File(out.parentFile, "${out.name}.part")
                        zip.getInputStream(e).use { ins ->
                            FileOutputStream(part).use { fos ->
                                var n = ins.read(buf)
                                while (n != -1) {
                                    fos.write(buf, 0, n)
                                    n = ins.read(buf)
                                }
                            }
                        }
                        if (out.exists()) out.delete()
                        if (part.renameTo(out)) {
                            extracted++
                        } else {
                            part.delete()
                        }
                    }
                }
            }
            extracted
        }
    }

    override suspend fun inspectApk(apkPath: String): ApkInspectInfo {
        return withContext(fileDispatcher) {
            val pm = activity.packageManager
            val flags = PackageManager.GET_PERMISSIONS
            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageArchiveInfo(apkPath, PackageManager.PackageInfoFlags.of(flags.toLong()))
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageArchiveInfo(apkPath, flags)
            }
            val appInfo = pkgInfo?.applicationInfo?.apply {
                sourceDir = apkPath
                publicSourceDir = apkPath
            }
            val label = appInfo?.loadLabel(pm)?.toString() ?: File(apkPath).nameWithoutExtension
            val vCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                pkgInfo?.longVersionCode ?: 0L
            } else {
                @Suppress("DEPRECATION")
                (pkgInfo?.versionCode?.toLong() ?: 0L)
            }
            val iconBytes = appInfo?.loadIcon(pm)?.let { drawable ->
                val bmp = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
                val c = Canvas(bmp)
                drawable.setBounds(0, 0, 96, 96)
                drawable.draw(c)
                ByteArrayOutputStream().also { baos ->
                    bmp.compress(Bitmap.CompressFormat.PNG, 90, baos)
                    bmp.recycle()
                }.toByteArray()
            }
            val canInstall = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                pm.canRequestPackageInstalls()
            } else {
                true
            }
            ApkInspectInfo(
                path = apkPath,
                packageName = pkgInfo?.packageName ?: "unknown",
                appLabel = label,
                versionName = pkgInfo?.versionName ?: "1.0",
                versionCode = vCode,
                minSdk = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    appInfo?.minSdkVersion?.toLong() ?: 26L
                } else {
                    26L
                },
                targetSdk = appInfo?.targetSdkVersion?.toLong() ?: 34L,
                permissions = pkgInfo?.requestedPermissions?.toList() ?: emptyList(),
                iconPngBytes = iconBytes,
                canRequestInstall = canInstall,
            )
        }
    }

    override suspend fun installApk(apkPath: String): Boolean {
        return withContext(Dispatchers.Main) {
            val pm = activity.packageManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !pm.canRequestPackageInstalls()) {
                val permIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${activity.packageName}"),
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                activity.startActivity(permIntent)
                return@withContext false
            }
            val uri = FileProvider.getUriForFile(
                activity,
                "${activity.packageName}.fileprovider",
                File(apkPath),
            )
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(installIntent)
            true
        }
    }

    override suspend fun analyzeStorage(rootPath: String, analyzeId: String?): StorageAnalyzeResult {
        val cancelFlag = if (analyzeId != null) AtomicBoolean(false).also { activeAnalyzes[analyzeId] = it } else null
        return withContext(fileDispatcher) {
            try {
                val root = File(rootPath)
                val allFiles = mutableListOf<File>()
                val folderSizes = mutableMapOf<String, Long>()
                val junk = mutableListOf<NativeFileEntry>()

                val topDirs = runCatching { root.listFiles() }.getOrNull() ?: emptyArray()
                for (top in topDirs) {
                    if (cancelFlag?.get() == true) {
                        return@withContext StorageAnalyzeResult(emptyList(), emptyList(), emptyList(), emptyList(), 0L, cancelled = true)
                    }
                    if (top.name == NexoraFileJobService.TRASH_DIR_NAME) continue
                    val topSymlink = runCatching { Files.isSymbolicLink(top.toPath()) }.getOrDefault(false)
                    if (top.isDirectory && !topSymlink) {
                        var dirBytes = 0L
                        val stack = ArrayDeque<File>()
                        stack.addLast(top)
                        while (stack.isNotEmpty()) {
                            if (cancelFlag?.get() == true) {
                                return@withContext StorageAnalyzeResult(emptyList(), emptyList(), emptyList(), emptyList(), 0L, cancelled = true)
                            }
                            val cur = stack.removeLast()
                            val children = runCatching { cur.listFiles() }.getOrNull()
                            if (children != null && children.isEmpty() && cur != top) {
                                junk.add(toNativeEntry(cur))
                                continue
                            }
                            if (children == null) continue
                            for (c in children) {
                                val syml = runCatching { Files.isSymbolicLink(c.toPath()) }.getOrDefault(false)
                                if (syml) continue
                                if (c.isDirectory) {
                                    if (c.name == ".thumbnails" || c.name.equals("cache", true)) {
                                        val (cacheBytes, _, _) = computeFolderStats(c, cancelFlag)
                                        if (cacheBytes > 0) {
                                            junk.add(
                                                toNativeEntry(c).copy(sizeBytes = cacheBytes),
                                            )
                                        }
                                        dirBytes += cacheBytes
                                    } else {
                                        stack.addLast(c)
                                    }
                                } else {
                                    val len = c.length()
                                    dirBytes += len
                                    allFiles.add(c)
                                    val lower = c.name.lowercase(Locale.US)
                                    if (lower.endsWith(".tmp") ||
                                        lower.endsWith(".log") ||
                                        lower.endsWith(".bak") ||
                                        lower.endsWith(".part") ||
                                        (lower.endsWith(".apk") && c.absolutePath.contains("Download", true))
                                    ) {
                                        junk.add(toNativeEntry(c))
                                    }
                                }
                            }
                        }
                        folderSizes[top.absolutePath] = dirBytes
                    } else if (top.isFile) {
                        allFiles.add(top)
                    }
                }

                val largestFiles = allFiles
                    .sortedByDescending { it.length() }
                    .take(30)
                    .map { toNativeEntry(it) }

                val largestFolders = folderSizes.entries
                    .sortedByDescending { it.value }
                    .take(20)
                    .map { (path, bytes) -> toNativeEntry(File(path)).copy(sizeBytes = bytes) }

                // Two-phase duplicate detection: group by exact byte size > 4 KB, then hash via SHA-256
                val duplicates = mutableListOf<DuplicateGroupInfo>()
                var reclaimable = junk.sumOf { it.sizeBytes }
                val bySize = allFiles.filter { it.length() >= 4096L }.groupBy { it.length() }
                for ((sz, sameSizeFiles) in bySize) {
                    if (sameSizeFiles.size < 2) continue
                    if (cancelFlag?.get() == true) break
                    val byHash = mutableMapOf<String, MutableList<NativeFileEntry>>()
                    for (f in sameSizeFiles) {
                        val sha = computeQuickSha256(f) ?: continue
                        byHash.getOrPut(sha) { mutableListOf() }.add(toNativeEntry(f))
                    }
                    for ((sha, dupList) in byHash) {
                        if (dupList.size >= 2) {
                            duplicates.add(DuplicateGroupInfo(sha, sz, dupList))
                            reclaimable += sz * (dupList.size - 1)
                        }
                    }
                }

                StorageAnalyzeResult(
                    largestFiles = largestFiles,
                    largestFolders = largestFolders,
                    duplicates = duplicates,
                    junkFiles = junk.take(120),
                    totalReclaimableBytes = reclaimable,
                    cancelled = cancelFlag?.get() == true,
                )
            } finally {
                if (analyzeId != null) activeAnalyzes.remove(analyzeId)
            }
        }
    }

    override fun cancelAnalyze(analyzeId: String) {
        activeAnalyzes[analyzeId]?.set(true)
    }

    override suspend fun setAsWallpaperOrOpenWith(
        path: String,
        mimeType: String,
        asWallpaper: Boolean,
    ): Boolean {
        return withContext(fileDispatcher) {
            if (asWallpaper) {
                runCatching {
                    val wm = WallpaperManager.getInstance(activity.applicationContext)
                    FileInputStream(File(path)).use { wm.setStream(it) }
                    true
                }.getOrDefault(false)
            } else {
                withContext(Dispatchers.Main) {
                    runCatching {
                        val uri = if (path.startsWith("content://")) {
                            Uri.parse(path)
                        } else {
                            FileProvider.getUriForFile(
                                activity,
                                "${activity.packageName}.fileprovider",
                                File(path),
                            )
                        }
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, mimeType.ifBlank { "*/*" })
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        activity.startActivity(Intent.createChooser(intent, "Open with"))
                        true
                    }.getOrDefault(false)
                }
            }
        }
    }

    private fun toNativeEntry(file: File): NativeFileEntry {
        val isDir = file.isDirectory
        val name = file.name.ifBlank { file.absolutePath }
        val ext = if (isDir) "" else name.substringAfterLast('.', "").lowercase(Locale.US)
        val mime = if (isDir) "inode/directory" else mimeForExt(ext)
        val symlink = runCatching { Files.isSymbolicLink(file.toPath()) }.getOrDefault(false)
        val childCount = if (isDir && !symlink) {
            runCatching { file.list()?.size?.toLong() }.getOrNull()
        } else {
            null
        }
        return NativeFileEntry(
            path = file.absolutePath,
            name = name,
            extension = ext,
            isDirectory = isDir,
            isHidden = name.startsWith(".") || file.isHidden,
            isSymlink = symlink,
            isRestricted = !file.canRead(),
            sizeBytes = if (isDir) 0L else file.length(),
            modifiedMs = file.lastModified(),
            mimeType = mime,
            kind = classifyKind(isDir, ext, mime),
            childCount = childCount,
            safUri = null,
            safDocId = null,
        )
    }

    private fun sortEntries(
        list: MutableList<NativeFileEntry>,
        sortBy: FileSortField,
        ascending: Boolean,
        foldersFirst: Boolean,
    ) {
        val comparator = Comparator<NativeFileEntry> { a, b ->
            if (foldersFirst && a.isDirectory != b.isDirectory) {
                return@Comparator if (a.isDirectory) -1 else 1
            }
            val cmp = when (sortBy) {
                FileSortField.NAME -> a.name.lowercase(Locale.US).compareTo(b.name.lowercase(Locale.US))
                FileSortField.SIZE -> a.sizeBytes.compareTo(b.sizeBytes)
                FileSortField.MODIFIED -> a.modifiedMs.compareTo(b.modifiedMs)
                FileSortField.TYPE -> a.extension.compareTo(b.extension)
            }
            if (ascending) cmp else -cmp
        }
        list.sortWith(comparator)
    }

    private fun computeFolderStats(dir: File, cancelFlag: AtomicBoolean?): Triple<Long, Long, Long> {
        var bytes = 0L
        var files = 0L
        var folders = 0L
        val stack = ArrayDeque<File>()
        stack.addLast(dir)
        while (stack.isNotEmpty()) {
            if (cancelFlag?.get() == true) break
            val cur = stack.removeLast()
            val children = runCatching { cur.listFiles() }.getOrNull() ?: continue
            for (c in children) {
                val symlink = runCatching { Files.isSymbolicLink(c.toPath()) }.getOrDefault(false)
                if (symlink) continue
                if (c.isDirectory) {
                    folders++
                    stack.addLast(c)
                } else {
                    files++
                    bytes += c.length()
                }
            }
        }
        return Triple(bytes, files, folders)
    }

    private fun decodeImageThumb(path: String, maxPx: Int): Bitmap? {
        val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, opts)
        if (opts.outWidth <= 0 || opts.outHeight <= 0) return null
        var sample = 1
        while (opts.outWidth / sample > maxPx * 2 || opts.outHeight / sample > maxPx * 2) {
            sample *= 2
        }
        val decOpts = BitmapFactory.Options().apply {
            inSampleSize = sample
            inPreferredConfig = Bitmap.Config.RGB_565
        }
        val raw = BitmapFactory.decodeFile(path, decOpts) ?: return null
        return scaleDownBitmap(raw, maxPx)
    }

    private fun decodeVideoThumb(path: String, maxPx: Int): Bitmap? {
        val raw = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            runCatching {
                ThumbnailUtils.createVideoThumbnail(File(path), android.util.Size(maxPx, maxPx), null)
            }.getOrNull()
        } else {
            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(path)
                retriever.frameAtTime
            } catch (_: Exception) {
                null
            } finally {
                runCatching { retriever.release() }
            }
        } ?: return null
        return scaleDownBitmap(raw, maxPx)
    }

    private fun decodePdfThumb(path: String, maxPx: Int): Bitmap? {
        return runCatching {
            ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    if (renderer.pageCount <= 0) return null
                    renderer.openPage(0).use { page ->
                        val ratio = maxPx.toFloat() / max(1, page.width)
                        val h = max(32, (page.height * ratio).roundToInt())
                        val bmp = Bitmap.createBitmap(maxPx, h, Bitmap.Config.RGB_565)
                        bmp.eraseColor(android.graphics.Color.WHITE)
                        page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        bmp
                    }
                }
            }
        }.getOrNull()
    }

    private fun decodeApkIcon(path: String, maxPx: Int): Bitmap? {
        val pm = activity.packageManager
        val pkg = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageArchiveInfo(path, PackageManager.PackageInfoFlags.of(0L))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageArchiveInfo(path, 0)
        } ?: return null
        val app = pkg.applicationInfo?.apply {
            sourceDir = path
            publicSourceDir = path
        } ?: return null
        val drawable = app.loadIcon(pm)
        val sz = maxPx.coerceIn(48, 128)
        val bmp = Bitmap.createBitmap(sz, sz, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        drawable.setBounds(0, 0, sz, sz)
        drawable.draw(canvas)
        return bmp
    }

    private fun scaleDownBitmap(src: Bitmap, maxPx: Int): Bitmap {
        val longest = max(src.width, src.height)
        if (longest <= maxPx) return src
        val ratio = maxPx.toFloat() / longest
        val w = max(16, (src.width * ratio).roundToInt())
        val h = max(16, (src.height * ratio).roundToInt())
        val scaled = Bitmap.createScaledBitmap(src, w, h, true)
        if (scaled != src) src.recycle()
        return scaled
    }

    private fun computeQuickSha256(file: File): String? {
        return runCatching {
            val md = MessageDigest.getInstance("SHA-256")
            val buf = ByteArray(64 * 1024)
            FileInputStream(file).use { fis ->
                var n = fis.read(buf)
                while (n != -1) {
                    md.update(buf, 0, n)
                    n = fis.read(buf)
                }
            }
            md.digest().joinToString("") { "%02x".format(it) }
        }.getOrNull()
    }

    private fun sanitizeChildName(name: String): String? {
        val trimmed = name.trim()
        if (trimmed.isEmpty() || trimmed == "." || trimmed == ".." || trimmed.contains('/') || trimmed.contains('\\')) {
            return null
        }
        return trimmed
    }

    private fun mimeForExt(ext: String): String {
        if (ext.isEmpty()) return "application/octet-stream"
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext) ?: when (ext) {
            "md" -> "text/markdown"
            "json" -> "application/json"
            "apk" -> "application/vnd.android.package-archive"
            "7z" -> "application/x-7z-compressed"
            else -> "application/octet-stream"
        }
    }

    private fun classifyKind(isDir: Boolean, ext: String, mime: String): FileEntryKind {
        if (isDir) return FileEntryKind.DIRECTORY
        return when {
            ext == "pdf" -> FileEntryKind.PDF
            ext == "apk" -> FileEntryKind.APK
            ext in setOf("zip", "7z", "tar", "gz", "bz2", "xz", "rar") -> FileEntryKind.ARCHIVE
            ext in setOf("jpg", "jpeg", "png", "webp", "gif", "bmp", "heic", "avif") ||
                mime.startsWith("image/") -> FileEntryKind.IMAGE
            ext in setOf("mp4", "mkv", "webm", "avi", "mov", "3gp") ||
                mime.startsWith("video/") -> FileEntryKind.VIDEO
            ext in setOf("mp3", "aac", "wav", "flac", "ogg", "m4a", "opus") ||
                mime.startsWith("audio/") -> FileEntryKind.AUDIO
            ext in setOf("dart", "kt", "java", "js", "ts", "py", "json", "xml", "yaml", "yml", "html", "css", "sh") ->
                FileEntryKind.CODE
            ext in setOf("txt", "md", "csv", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "rtf", "odt") ||
                mime.startsWith("text/") -> FileEntryKind.DOCUMENT
            else -> FileEntryKind.OTHER
        }
    }
}
