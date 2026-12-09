package com.nexora.app

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.StatFs
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import android.util.Size
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.Locale
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors
import kotlin.math.max

/**
 * Shared storage access, MediaStore indexer, SAF directory grant handler,
 * FileProvider external "Open with" launcher, and Android PrintManager bridge.
 */
class NexoraStoragePlugin(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.nexora.app/storage"
        private const val REQ_SAF_TREE = 9102
        private const val REQ_CAMERA_CAPTURE = 9103
    }

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingSafResult: MethodChannel.Result? = null
    private var pendingCameraResult: MethodChannel.Result? = null
    private var pendingCameraPath: String? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getStoragePermissionState" -> {
                val isPlay = BuildConfig.IS_PLAY_FLAVOR
                val hasManage = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    Environment.isExternalStorageManager()
                } else {
                    false
                }
                val safUris = activity.contentResolver.persistedUriPermissions
                    .filter { it.isReadPermission }
                    .map { it.uri.toString() }
                result.success(
                    mapOf(
                        "isPlayFlavor" to isPlay,
                        "hasManageAllFiles" to hasManage,
                        "sdkInt" to Build.VERSION.SDK_INT,
                        "grantedSafUris" to safUris,
                    ),
                )
            }

            "requestManageExternalStorage" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    try {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                            Uri.parse("package:${activity.packageName}"),
                        )
                        activity.startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        try {
                            activity.startActivity(
                                Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION),
                            )
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                } else {
                    result.success(false)
                }
            }

            "openSafDirectoryPicker" -> {
                if (pendingSafResult != null) {
                    pendingSafResult?.error("CANCELLED", "Superseded", null)
                }
                pendingSafResult = result
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                    addFlags(
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                            Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
                    )
                }
                @Suppress("DEPRECATION")
                activity.startActivityForResult(intent, REQ_SAF_TREE)
            }

            "scanDevicePdfs" -> {
                val includeFilesystem = call.argument<Boolean>("includeFilesystem") ?: true
                executor.execute {
                    val found = scanPdfs(includeFilesystem)
                    mainHandler.post { result.success(found) }
                }
            }

            "printPdfDocument" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                val jobName = call.argument<String>("jobName") ?: "NEXORA Document"
                try {
                    val printManager = activity.getSystemService(Activity.PRINT_SERVICE) as PrintManager
                    printManager.print(jobName, LocalPdfPrintAdapter(activity, path, jobName), null)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("PRINT_ERROR", e.message, null)
                }
            }

            "openWithExternalApp" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                val mime = call.argument<String>("mimeType") ?: "application/pdf"
                try {
                    val contentUri = if (path.startsWith("content://")) {
                        Uri.parse(path)
                    } else {
                        FileProvider.getUriForFile(
                            activity,
                            "${activity.packageName}.fileprovider",
                            File(path),
                        )
                    }
                    val viewIntent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(contentUri, mime)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    val chooser = Intent.createChooser(viewIntent, "Open with")
                    activity.startActivity(chooser)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("OPEN_WITH_ERROR", e.message, null)
                }
            }

            "deleteStorageFile" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                executor.execute {
                    val ok = try {
                        if (path.startsWith("content://")) {
                            DocumentsContract.deleteDocument(activity.contentResolver, Uri.parse(path))
                        } else {
                            File(path).delete()
                        }
                    } catch (_: Exception) {
                        false
                    }
                    mainHandler.post { result.success(ok) }
                }
            }

            "queryMediaStoreImages" -> {
                val bucketId = call.argument<String>("bucketId")
                val queryText = call.argument<String>("query")
                val limit = (call.argument<Int>("limit") ?: 400).coerceIn(1, 2000)
                executor.execute {
                    val data = queryMediaImages(bucketId, queryText, limit)
                    mainHandler.post { result.success(data) }
                }
            }

            "loadMediaThumbnail" -> {
                val uriOrPath = call.argument<String>("uriOrPath") ?: return result.error("ARGS", "Missing uriOrPath", null)
                val maxSize = (call.argument<Int>("maxSize") ?: 260).coerceIn(64, 512)
                executor.execute {
                    val bytes = decodeThumbnailBytes(uriOrPath, maxSize)
                    mainHandler.post { result.success(bytes) }
                }
            }

            "readUriBytes" -> {
                val uriOrPath = call.argument<String>("uriOrPath") ?: return result.error("ARGS", "Missing uriOrPath", null)
                executor.execute {
                    val bytes = readBytesFromPathOrUri(uriOrPath)
                    mainHandler.post { result.success(bytes) }
                }
            }

            "captureCameraImage" -> {
                if (pendingCameraResult != null) {
                    pendingCameraResult?.error("CANCELLED", "Superseded", null)
                }
                val outFile = File(activity.cacheDir, "cam_${System.currentTimeMillis()}.jpg")
                pendingCameraPath = outFile.absolutePath
                pendingCameraResult = result
                val contentUri = FileProvider.getUriForFile(
                    activity,
                    "${activity.packageName}.fileprovider",
                    outFile,
                )
                val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                    putExtra(MediaStore.EXTRA_OUTPUT, contentUri)
                    addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                @Suppress("DEPRECATION")
                activity.startActivityForResult(intent, REQ_CAMERA_CAPTURE)
            }

            "saveImageToGalleryMediaStore" -> {
                val sourcePath = call.argument<String>("sourcePath") ?: return result.error("ARGS", "Missing sourcePath", null)
                val displayName = call.argument<String>("displayName") ?: "NEXORA_${System.currentTimeMillis()}.jpg"
                val mimeType = call.argument<String>("mimeType") ?: "image/jpeg"
                executor.execute {
                    val savedUri = insertImageIntoMediaStore(sourcePath, displayName, mimeType)
                    mainHandler.post { result.success(savedUri) }
                }
            }

            "getDeviceStorageStats" -> {
                executor.execute {
                    val stats = collectDeviceStorageStats()
                    mainHandler.post { result.success(stats) }
                }
            }

            "queryMediaStoreFileCategories" -> {
                val categoryFilter = call.argument<String>("category")
                executor.execute {
                    val res = queryFileCategories(categoryFilter)
                    mainHandler.post { result.success(res) }
                }
            }

            "listSafDirectory" -> {
                val treeUri = call.argument<String>("treeUri")
                val docId = call.argument<String>("documentId")
                if (treeUri.isNullOrBlank()) {
                    return result.success(emptyList<Map<String, Any?>>())
                }
                executor.execute {
                    val rows = listSafChildren(treeUri, docId)
                    mainHandler.post { result.success(rows) }
                }
            }

            else -> result.notImplemented()
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == REQ_CAMERA_CAPTURE) {
            val res = pendingCameraResult
            val path = pendingCameraPath
            pendingCameraResult = null
            pendingCameraPath = null
            if (resultCode == Activity.RESULT_OK && path != null && File(path).exists()) {
                res?.success(path)
            } else {
                res?.success(null)
            }
            return true
        }
        if (requestCode != REQ_SAF_TREE) return false
        val res = pendingSafResult
        pendingSafResult = null
        val treeUri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (treeUri != null) {
            try {
                val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                activity.contentResolver.takePersistableUriPermission(treeUri, flags)
            } catch (_: Exception) {
            }
            res?.success(treeUri.toString())
        } else {
            res?.success(null)
        }
        return true
    }

    private fun queryMediaImages(
        bucketId: String?,
        queryText: String?,
        limit: Int,
    ): Map<String, Any> {
        val images = mutableListOf<Map<String, Any>>()
        val albums = linkedMapOf<String, MutableMap<String, Any>>()
        try {
            val collection = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
            val projection = arrayOf(
                MediaStore.Images.Media._ID,
                MediaStore.Images.Media.DISPLAY_NAME,
                MediaStore.Images.Media.BUCKET_ID,
                MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
                MediaStore.Images.Media.SIZE,
                MediaStore.Images.Media.DATE_MODIFIED,
                MediaStore.Images.Media.WIDTH,
                MediaStore.Images.Media.HEIGHT,
                MediaStore.Images.Media.DATA,
            )
            val needle = queryText?.trim()?.lowercase()
            activity.contentResolver.query(
                collection,
                projection,
                null,
                null,
                "${MediaStore.Images.Media.DATE_MODIFIED} DESC",
            )?.use { c ->
                val idCol = c.getColumnIndex(MediaStore.Images.Media._ID)
                val nameCol = c.getColumnIndex(MediaStore.Images.Media.DISPLAY_NAME)
                val bIdCol = c.getColumnIndex(MediaStore.Images.Media.BUCKET_ID)
                val bNameCol = c.getColumnIndex(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)
                val sizeCol = c.getColumnIndex(MediaStore.Images.Media.SIZE)
                val modCol = c.getColumnIndex(MediaStore.Images.Media.DATE_MODIFIED)
                val wCol = c.getColumnIndex(MediaStore.Images.Media.WIDTH)
                val hCol = c.getColumnIndex(MediaStore.Images.Media.HEIGHT)
                val dataCol = c.getColumnIndex(MediaStore.Images.Media.DATA)

                while (c.moveToNext()) {
                    val id = if (idCol >= 0) c.getLong(idCol) else continue
                    val name = (if (nameCol >= 0) c.getString(nameCol) else null) ?: "IMG_$id.jpg"
                    val bId = (if (bIdCol >= 0) c.getString(bIdCol) else null) ?: "all"
                    val bName = (if (bNameCol >= 0) c.getString(bNameCol) else null) ?: "Camera"
                    val albumEntry = albums.getOrPut(bId) {
                        mutableMapOf("id" to bId, "name" to bName, "count" to 0)
                    }
                    albumEntry["count"] = (albumEntry["count"] as Int) + 1

                    if (!bucketId.isNullOrBlank() && bucketId != "all" && bId != bucketId) continue
                    if (!needle.isNullOrBlank() &&
                        !name.lowercase().contains(needle) &&
                        !bName.lowercase().contains(needle)
                    ) {
                        continue
                    }
                    if (images.size >= limit) continue

                    val contentUri = Uri.withAppendedPath(collection, id.toString()).toString()
                    val dataPath = if (dataCol >= 0) c.getString(dataCol) else null
                    val modSec = if (modCol >= 0) c.getLong(modCol) else 0L
                    images.add(
                        mapOf(
                            "contentUri" to contentUri,
                            "path" to (dataPath ?: contentUri),
                            "name" to name,
                            "albumId" to bId,
                            "albumName" to bName,
                            "sizeBytes" to (if (sizeCol >= 0) c.getLong(sizeCol) else 0L),
                            "modifiedMs" to modSec * 1000L,
                            "width" to (if (wCol >= 0) c.getInt(wCol) else 0),
                            "height" to (if (hCol >= 0) c.getInt(hCol) else 0),
                        ),
                    )
                }
            }
        } catch (_: Exception) {
        }
        return mapOf(
            "albums" to albums.values.toList(),
            "images" to images,
        )
    }

    private fun decodeThumbnailBytes(uriOrPath: String, maxSize: Int): ByteArray? {
        return try {
            val bmp = if (uriOrPath.startsWith("content://") && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                activity.contentResolver.loadThumbnail(Uri.parse(uriOrPath), Size(maxSize, maxSize), null)
            } else {
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                if (uriOrPath.startsWith("content://")) {
                    activity.contentResolver.openInputStream(Uri.parse(uriOrPath))?.use {
                        BitmapFactory.decodeStream(it, null, bounds)
                    }
                } else {
                    BitmapFactory.decodeFile(uriOrPath, bounds)
                }
                val dim = max(bounds.outWidth, bounds.outHeight)
                var sample = 1
                while (dim / sample > maxSize * 2) sample *= 2
                val opts = BitmapFactory.Options().apply { inSampleSize = sample }
                if (uriOrPath.startsWith("content://")) {
                    activity.contentResolver.openInputStream(Uri.parse(uriOrPath))?.use {
                        BitmapFactory.decodeStream(it, null, opts)
                    }
                } else {
                    BitmapFactory.decodeFile(uriOrPath, opts)
                }
            } ?: return null

            val out = ByteArrayOutputStream()
            bmp.compress(Bitmap.CompressFormat.JPEG, 82, out)
            bmp.recycle()
            out.toByteArray()
        } catch (_: Exception) {
            null
        }
    }

    private fun readBytesFromPathOrUri(uriOrPath: String): ByteArray? {
        return try {
            if (uriOrPath.startsWith("content://")) {
                activity.contentResolver.openInputStream(Uri.parse(uriOrPath))?.use { it.readBytes() }
            } else {
                File(uriOrPath).takeIf { it.exists() }?.readBytes()
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun insertImageIntoMediaStore(
        sourcePath: String,
        displayName: String,
        mimeType: String,
    ): String? {
        return try {
            val bytes = File(sourcePath).readBytes()
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, displayName)
                put(MediaStore.Images.Media.MIME_TYPE, mimeType)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/NEXORA")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
            }
            val resolver = activity.contentResolver
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return null
            resolver.openOutputStream(uri)?.use { out ->
                out.write(bytes)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            }
            uri.toString()
        } catch (_: Exception) {
            null
        }
    }

    private fun scanPdfs(includeFilesystem: Boolean): List<Map<String, Any>> {
        val byPath = linkedMapOf<String, Map<String, Any>>()

        // 1. Query MediaStore.Files for all visible PDFs (works without MANAGE_EXTERNAL_STORAGE).
        try {
            val collection = MediaStore.Files.getContentUri("external")
            val projection = arrayOf(
                MediaStore.Files.FileColumns._ID,
                MediaStore.Files.FileColumns.DISPLAY_NAME,
                MediaStore.Files.FileColumns.SIZE,
                MediaStore.Files.FileColumns.DATE_MODIFIED,
                MediaStore.Files.FileColumns.DATA,
            )
            val selection = "${MediaStore.Files.FileColumns.MIME_TYPE} = ?"
            val selectionArgs = arrayOf("application/pdf")
            activity.contentResolver.query(
                collection,
                projection,
                selection,
                selectionArgs,
                "${MediaStore.Files.FileColumns.DATE_MODIFIED} DESC",
            )?.use { cursor ->
                val idCol = cursor.getColumnIndex(MediaStore.Files.FileColumns._ID)
                val nameCol = cursor.getColumnIndex(MediaStore.Files.FileColumns.DISPLAY_NAME)
                val sizeCol = cursor.getColumnIndex(MediaStore.Files.FileColumns.SIZE)
                val modCol = cursor.getColumnIndex(MediaStore.Files.FileColumns.DATE_MODIFIED)
                val dataCol = cursor.getColumnIndex(MediaStore.Files.FileColumns.DATA)

                while (cursor.moveToNext()) {
                    val dataPath = if (dataCol >= 0) cursor.getString(dataCol) else null
                    val id = if (idCol >= 0) cursor.getLong(idCol) else -1L
                    val contentUri = if (id >= 0) "${collection}/$id" else null
                    val effectivePath = if (!dataPath.isNullOrBlank() && File(dataPath).canRead()) {
                        dataPath
                    } else {
                        contentUri
                    } ?: continue
                    val name = (if (nameCol >= 0) cursor.getString(nameCol) else null)
                        ?: File(effectivePath).name
                    val size = if (sizeCol >= 0) cursor.getLong(sizeCol) else 0L
                    val modifiedSec = if (modCol >= 0) cursor.getLong(modCol) else 0L
                    val folder = File(dataPath ?: effectivePath).parentFile?.name ?: "Device"

                    byPath[effectivePath] = mapOf(
                        "path" to effectivePath,
                        "name" to name,
                        "folder" to folder,
                        "sizeBytes" to size,
                        "modifiedMs" to modifiedSec * 1000L,
                    )
                }
            }
        } catch (_: Exception) {
        }

        // 2. Scan persisted SAF tree URIs (essential for Play flavor!).
        for (perm in activity.contentResolver.persistedUriPermissions) {
            if (!perm.isReadPermission) continue
            scanSafTreeForPdfs(perm.uri, byPath)
        }

        // 3. Recursive filesystem scan on sideload build when MANAGE_EXTERNAL_STORAGE is active.
        val hasAllFiles = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && Environment.isExternalStorageManager()
        if (includeFilesystem && hasAllFiles) {
            @Suppress("DEPRECATION")
            val root = Environment.getExternalStorageDirectory()
            walkPdfTree(root, byPath, depth = 0)
        }

        return byPath.values.toList()
    }

    private fun scanSafTreeForPdfs(treeUri: Uri, out: MutableMap<String, Map<String, Any>>) {
        try {
            val rootDocId = DocumentsContract.getTreeDocumentId(treeUri)
            scanSafFolder(treeUri, rootDocId, folderName = rootDocId.substringAfterLast('/'), out = out, depth = 0)
        } catch (_: Exception) {
        }
    }

    private fun scanSafFolder(
        treeUri: Uri,
        parentDocId: String,
        folderName: String,
        out: MutableMap<String, Map<String, Any>>,
        depth: Int,
    ) {
        if (depth > 4 || out.size >= 1500) return
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        activity.contentResolver.query(childrenUri, projection, null, null, null)?.use { c ->
            val idIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            val mimeIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
            val sizeIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
            val modIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
            while (c.moveToNext()) {
                val docId = c.getString(idIdx) ?: continue
                val name = c.getString(nameIdx) ?: docId
                val mime = c.getString(mimeIdx) ?: ""
                if (mime == DocumentsContract.Document.MIME_TYPE_DIR) {
                    scanSafFolder(treeUri, docId, name, out, depth + 1)
                } else if (mime == "application/pdf" || name.lowercase().endsWith(".pdf")) {
                    val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId).toString()
                    out[docUri] = mapOf(
                        "path" to docUri,
                        "name" to name,
                        "folder" to (folderName.ifEmpty { "SAF Folder" }),
                        "sizeBytes" to if (sizeIdx >= 0) c.getLong(sizeIdx) else 0L,
                        "modifiedMs" to if (modIdx >= 0) c.getLong(modIdx) else System.currentTimeMillis(),
                    )
                }
            }
        }
    }

    private fun walkPdfTree(dir: File, out: MutableMap<String, Map<String, Any>>, depth: Int) {
        if (depth > 6 || out.size >= 1500 || !dir.canRead()) return
        val children = dir.listFiles() ?: return
        for (child in children) {
            if (child.isDirectory) {
                val name = child.name
                if (name == "Android" || name.startsWith(".")) continue
                walkPdfTree(child, out, depth + 1)
            } else if (child.isFile && child.name.lowercase().endsWith(".pdf")) {
                out[child.absolutePath] = mapOf(
                    "path" to child.absolutePath,
                    "name" to child.name,
                    "folder" to (dir.name.ifEmpty { "Storage" }),
                    "sizeBytes" to child.length(),
                    "modifiedMs" to child.lastModified(),
                )
            }
        }
    }

    private class LocalPdfPrintAdapter(
        private val activity: Activity,
        private val path: String,
        private val jobName: String,
    ) : PrintDocumentAdapter() {
        override fun onLayout(
            oldAttributes: PrintAttributes?,
            newAttributes: PrintAttributes?,
            cancellationSignal: CancellationSignal?,
            callback: LayoutResultCallback,
            extras: Bundle?,
        ) {
            if (cancellationSignal?.isCanceled == true) {
                callback.onLayoutCancelled()
                return
            }
            val info = PrintDocumentInfo.Builder(jobName)
                .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
                .setPageCount(PrintDocumentInfo.PAGE_COUNT_UNKNOWN)
                .build()
            callback.onLayoutFinished(info, true)
        }

        override fun onWrite(
            pages: Array<out PageRange>?,
            destination: ParcelFileDescriptor,
            cancellationSignal: CancellationSignal?,
            callback: WriteResultCallback,
        ) {
            try {
                val inputStream = if (path.startsWith("content://")) {
                    activity.contentResolver.openInputStream(Uri.parse(path))
                } else {
                    FileInputStream(File(path))
                }
                if (inputStream == null) {
                    callback.onWriteFailed("Unable to open PDF")
                    return
                }
                inputStream.use { input ->
                    FileOutputStream(destination.fileDescriptor).use { out ->
                        input.copyTo(out)
                    }
                }
                callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
            } catch (e: Exception) {
                callback.onWriteFailed(e.message)
            }
        }
    }

    private fun collectDeviceStorageStats(): Map<String, Any?> {
        val extRoot = Environment.getExternalStorageDirectory()
        val stat = StatFs(extRoot.path)
        val total = stat.totalBytes
        val free = stat.availableBytes
        val used = (total - free).coerceAtLeast(0L)

        val downloads = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS).absolutePath
        val dcim = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DCIM).absolutePath
        val documents = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS).absolutePath
        val pictures = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES).absolutePath

        val waModern = File(extRoot, "Android/media/com.whatsapp/WhatsApp/Media")
        val waLegacy = File(extRoot, "WhatsApp/Media")
        val whatsappPath = when {
            waModern.exists() -> waModern.absolutePath
            waLegacy.exists() -> waLegacy.absolutePath
            else -> null
        }

        return mapOf(
            "totalBytes" to total,
            "freeBytes" to free,
            "usedBytes" to used,
            "internalRoot" to extRoot.absolutePath,
            "downloadsDir" to downloads,
            "dcimDir" to dcim,
            "documentsDir" to documents,
            "picturesDir" to pictures,
            "whatsappMediaDir" to whatsappPath,
        )
    }

    private fun queryFileCategories(categoryFilter: String?): Map<String, Any?> {
        val counts = mutableMapOf(
            "images" to 0,
            "videos" to 0,
            "audio" to 0,
            "documents" to 0,
            "downloads" to 0,
            "apks" to 0,
            "archives" to 0,
            "recent" to 0,
        )
        val sizes = mutableMapOf(
            "images" to 0L,
            "videos" to 0L,
            "audio" to 0L,
            "documents" to 0L,
            "downloads" to 0L,
            "apks" to 0L,
            "archives" to 0L,
            "recent" to 0L,
        )
        val items = mutableListOf<Map<String, Any?>>()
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
                while (c.moveToNext() && scanned < 6000) {
                    scanned++
                    val id = c.getLong(idCol)
                    val path = c.getString(dataCol) ?: ""
                    val name = c.getString(nameCol) ?: File(path).name
                    val mime = c.getString(mimeCol) ?: ""
                    val size = c.getLong(sizeCol)
                    val modSec = c.getLong(modCol)
                    val mediaType = c.getInt(typeCol)
                    val ext = name.substringAfterLast('.', "").lowercase(Locale.US)

                    val matchedCats = mutableListOf<String>()
                    when {
                        mediaType == MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE || imgExts.contains(ext) ->
                            matchedCats.add("images")
                        mediaType == MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO || vidExts.contains(ext) ->
                            matchedCats.add("videos")
                        mediaType == MediaStore.Files.FileColumns.MEDIA_TYPE_AUDIO || audExts.contains(ext) ->
                            matchedCats.add("audio")
                    }
                    if (docExts.contains(ext)) matchedCats.add("documents")
                    if (ext == "apk") matchedCats.add("apks")
                    if (arcExts.contains(ext)) matchedCats.add("archives")
                    if (path.contains("/Download/", ignoreCase = true) ||
                        path.contains("/Downloads/", ignoreCase = true)
                    ) {
                        matchedCats.add("downloads")
                    }
                    if (modSec >= sevenDaysAgoSec) {
                        matchedCats.add("recent")
                    }

                    for (cat in matchedCats) {
                        counts[cat] = (counts[cat] ?: 0) + 1
                        sizes[cat] = (sizes[cat] ?: 0L) + size
                    }

                    if (categoryFilter != null &&
                        matchedCats.contains(categoryFilter) &&
                        items.size < 400
                    ) {
                        val contentUri = Uri.withAppendedPath(filesUri, id.toString()).toString()
                        items.add(
                            mapOf(
                                "uri" to contentUri,
                                "path" to path,
                                "name" to name,
                                "mimeType" to mime,
                                "sizeBytes" to size,
                                "modifiedMs" to (modSec * 1000L),
                            ),
                        )
                    }
                }
            }
        }
        return mapOf(
            "counts" to counts,
            "sizes" to sizes,
            "items" to items,
        )
    }

    private fun listSafChildren(treeUriStr: String, docId: String?): List<Map<String, Any?>> {
        val list = mutableListOf<Map<String, Any?>>()
        val treeUri = Uri.parse(treeUriStr)
        val parentDocId = docId ?: DocumentsContract.getTreeDocumentId(treeUri)
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        val proj = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        runCatching {
            activity.contentResolver.query(childrenUri, proj, null, null, null)?.use { c ->
                val idCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                val nameCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                val mimeCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_MIME_TYPE)
                val sizeCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_SIZE)
                val modCol = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_LAST_MODIFIED)

                while (c.moveToNext()) {
                    val childId = c.getString(idCol)
                    val mime = c.getString(mimeCol) ?: ""
                    val childUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, childId).toString()
                    list.add(
                        mapOf(
                            "documentId" to childId,
                            "uri" to childUri,
                            "name" to (c.getString(nameCol) ?: childId),
                            "mimeType" to mime,
                            "isDirectory" to (mime == DocumentsContract.Document.MIME_TYPE_DIR),
                            "sizeBytes" to c.getLong(sizeCol),
                            "modifiedMs" to c.getLong(modCol),
                        ),
                    )
                }
            }
        }
        return list
    }
}
