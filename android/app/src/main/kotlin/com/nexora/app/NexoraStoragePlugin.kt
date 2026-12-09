package com.nexora.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors

/**
 * Shared storage access, MediaStore indexer, SAF directory grant handler,
 * FileProvider external "Open with" launcher, and Android PrintManager bridge.
 */
class NexoraStoragePlugin(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.nexora.app/storage"
        private const val REQ_SAF_TREE = 9102
    }

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingSafResult: MethodChannel.Result? = null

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

            else -> result.notImplemented()
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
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
}
