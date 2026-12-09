package com.nexora.app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.pdf.PdfDocument
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Native Android PDF rendering, thumbnail generation, compression, image-to-PDF,
 * and page manipulation using built-in android.graphics.pdf.PdfRenderer and
 * PdfDocument (zero PDFium native binary overhead). Supports file paths and content:// URIs.
 */
class PdfToolboxPlugin(private val context: Context) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.nexora.app/pdf"
    }

    private val renderExecutor = Executors.newFixedThreadPool(2)
    private val thumbnailExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPageCount" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                runAsync(renderExecutor, result) { getPageCount(path) }
            }
            "renderPage" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                val pageIndex = call.argument<Int>("pageIndex") ?: 0
                val targetWidth = call.argument<Int>("targetWidth") ?: 1080
                val rotation = call.argument<Int>("rotation") ?: 0
                runAsync(renderExecutor, result) { renderPage(path, pageIndex, targetWidth, rotation) }
            }
            "renderThumbnail" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                val outputPath = call.argument<String>("outputPath") ?: return result.error("ARGS", "Missing outputPath", null)
                val maxWidth = call.argument<Int>("maxWidth") ?: 260
                runAsync(thumbnailExecutor, result) { renderThumbnail(path, outputPath, maxWidth) }
            }
            "searchText" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                val query = call.argument<String>("query") ?: ""
                runAsync(renderExecutor, result) { searchText(path, query) }
            }
            "exportTransformedPdf" -> {
                val sourcePath = call.argument<String>("sourcePath") ?: return result.error("ARGS", "Missing sourcePath", null)
                val pageIndices = call.argument<List<Int>>("pageIndices") ?: emptyList()
                val rotations = call.argument<List<Int>>("rotations") ?: emptyList()
                val outputPath = call.argument<String>("outputPath") ?: return result.error("ARGS", "Missing outputPath", null)
                runAsync(renderExecutor, result) { exportTransformedPdf(sourcePath, pageIndices, rotations, outputPath) }
            }
            "mergePdfs" -> {
                val sourcePaths = call.argument<List<String>>("sourcePaths") ?: emptyList()
                val outputPath = call.argument<String>("outputPath") ?: return result.error("ARGS", "Missing outputPath", null)
                runAsync(renderExecutor, result) { mergePdfs(sourcePaths, outputPath) }
            }
            "splitPdf" -> {
                val sourcePath = call.argument<String>("sourcePath") ?: return result.error("ARGS", "Missing sourcePath", null)
                val outputDir = call.argument<String>("outputDir") ?: return result.error("ARGS", "Missing outputDir", null)
                val baseName = call.argument<String>("baseName") ?: "split"
                runAsync(renderExecutor, result) { splitPdf(sourcePath, outputDir, baseName) }
            }
            "compressPdf" -> {
                val sourcePath = call.argument<String>("sourcePath") ?: return result.error("ARGS", "Missing sourcePath", null)
                val outputPath = call.argument<String>("outputPath") ?: return result.error("ARGS", "Missing outputPath", null)
                val quality = (call.argument<Int>("quality") ?: 65).coerceIn(25, 95)
                val scale = (call.argument<Double>("scale") ?: 1.2).toFloat().coerceIn(0.6f, 2.0f)
                runAsync(renderExecutor, result) { compressPdf(sourcePath, outputPath, quality, scale) }
            }
            "imagesToPdf" -> {
                val imagePaths = call.argument<List<String>>("imagePaths") ?: emptyList()
                val outputPath = call.argument<String>("outputPath") ?: return result.error("ARGS", "Missing outputPath", null)
                runAsync(renderExecutor, result) { imagesToPdf(imagePaths, outputPath) }
            }
            else -> result.notImplemented()
        }
    }

    private fun <T> runAsync(
        exec: java.util.concurrent.ExecutorService,
        result: MethodChannel.Result,
        block: () -> T
    ) {
        exec.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (e: Exception) {
                mainHandler.post { result.error("PDF_ERROR", e.message ?: "PDF operation failed", null) }
            }
        }
    }

    private fun openPfd(path: String): ParcelFileDescriptor {
        return if (path.startsWith("content://")) {
            context.contentResolver.openFileDescriptor(Uri.parse(path), "r")
                ?: throw IllegalStateException("Cannot open content URI: $path")
        } else {
            ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY)
        }
    }

    private fun getPageCount(path: String): Int {
        openPfd(path).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                return renderer.pageCount
            }
        }
    }

    private fun renderPage(path: String, pageIndex: Int, targetWidth: Int, rotation: Int): ByteArray {
        openPfd(path).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                require(pageIndex in 0 until renderer.pageCount) { "Page index out of bounds" }
                renderer.openPage(pageIndex).use { page ->
                    val safeWidth = targetWidth.coerceIn(180, 2000)
                    val scale = safeWidth.toFloat() / page.width.coerceAtLeast(1)
                    val height = (page.height * scale).roundToInt().coerceAtLeast(1)
                    val rawBitmap = Bitmap.createBitmap(safeWidth, height, Bitmap.Config.ARGB_8888)
                    val canvas = Canvas(rawBitmap)
                    canvas.drawColor(Color.WHITE)
                    page.render(rawBitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)

                    val finalBitmap = if (rotation % 360 != 0) {
                        val matrix = Matrix().apply { postRotate((rotation % 360).toFloat()) }
                        val rotated = Bitmap.createBitmap(rawBitmap, 0, 0, rawBitmap.width, rawBitmap.height, matrix, true)
                        if (rotated != rawBitmap) rawBitmap.recycle()
                        rotated
                    } else {
                        rawBitmap
                    }

                    val out = ByteArrayOutputStream()
                    finalBitmap.compress(Bitmap.CompressFormat.PNG, 92, out)
                    finalBitmap.recycle()
                    return out.toByteArray()
                }
            }
        }
    }

    private fun renderThumbnail(path: String, outputPath: String, maxWidth: Int): Map<String, Any> {
        openPfd(path).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                val count = renderer.pageCount
                val outFile = File(outputPath)
                outFile.parentFile?.mkdirs()
                if (!outFile.exists() && count > 0) {
                    renderer.openPage(0).use { page ->
                        val safeWidth = maxWidth.coerceIn(120, 420)
                        val scale = safeWidth.toFloat() / page.width.coerceAtLeast(1)
                        val height = (page.height * scale).roundToInt().coerceAtLeast(1)
                        val bmp = Bitmap.createBitmap(safeWidth, height, Bitmap.Config.ARGB_8888)
                        Canvas(bmp).drawColor(Color.WHITE)
                        page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        FileOutputStream(outFile).use { fos ->
                            bmp.compress(Bitmap.CompressFormat.PNG, 85, fos)
                        }
                        bmp.recycle()
                    }
                }
                return mapOf(
                    "pageCount" to count,
                    "thumbnailPath" to outFile.absolutePath,
                )
            }
        }
    }

    private fun searchText(path: String, query: String): Map<String, Any> {
        if (Build.VERSION.SDK_INT < 35) {
            return mapOf("supported" to false, "matches" to emptyList<Int>())
        }
        val needle = query.trim().lowercase()
        if (needle.isEmpty()) return mapOf("supported" to true, "matches" to emptyList<Int>())

        val matchingPages = mutableListOf<Int>()
        openPfd(path).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                for (i in 0 until renderer.pageCount) {
                    renderer.openPage(i).use { page ->
                        val text = page.textContents.joinToString(" ") { it.text }.lowercase()
                        if (text.contains(needle)) {
                            matchingPages.add(i)
                        }
                    }
                }
            }
        }
        return mapOf("supported" to true, "matches" to matchingPages)
    }

    private fun appendRenderedPage(
        renderer: PdfRenderer,
        srcIndex: Int,
        outDoc: PdfDocument,
        outPageNumber: Int,
        rotationDeg: Int,
        renderScale: Float,
        jpegQuality: Int?,
    ) {
        renderer.openPage(srcIndex).use { page ->
            val w = (page.width * renderScale).toInt().coerceAtLeast(1)
            val h = (page.height * renderScale).toInt().coerceAtLeast(1)
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            Canvas(bmp).drawColor(Color.WHITE)
            page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)

            val rot = rotationDeg % 360
            val rotatedBmp = if (rot != 0) {
                val m = Matrix().apply { postRotate(rot.toFloat()) }
                val r = Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, m, true)
                if (r != bmp) bmp.recycle()
                r
            } else {
                bmp
            }

            val finalBmp = if (jpegQuality != null) {
                val jpgOut = ByteArrayOutputStream()
                rotatedBmp.compress(Bitmap.CompressFormat.JPEG, jpegQuality, jpgOut)
                rotatedBmp.recycle()
                val bytes = jpgOut.toByteArray()
                BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
            } else {
                rotatedBmp
            }

            val pageInfo = PdfDocument.PageInfo.Builder(
                (finalBmp.width / renderScale).toInt().coerceAtLeast(1),
                (finalBmp.height / renderScale).toInt().coerceAtLeast(1),
                outPageNumber,
            ).create()
            val outPage = outDoc.startPage(pageInfo)
            outPage.canvas.scale(1f / renderScale, 1f / renderScale)
            outPage.canvas.drawBitmap(finalBmp, 0f, 0f, null)
            outDoc.finishPage(outPage)
            finalBmp.recycle()
        }
    }

    private fun exportTransformedPdf(
        sourcePath: String,
        pageIndices: List<Int>,
        rotations: List<Int>,
        outputPath: String,
    ): String {
        val outDoc = PdfDocument()
        try {
            openPfd(sourcePath).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    pageIndices.forEachIndexed { outIndex, srcIndex ->
                        if (srcIndex !in 0 until renderer.pageCount) return@forEachIndexed
                        val rot = rotations.getOrElse(outIndex) { 0 }
                        appendRenderedPage(renderer, srcIndex, outDoc, outIndex + 1, rot, 2f, null)
                    }
                }
            }
            val outFile = File(outputPath)
            outFile.parentFile?.mkdirs()
            FileOutputStream(outFile).use { fos -> outDoc.writeTo(fos) }
            return outFile.absolutePath
        } finally {
            outDoc.close()
        }
    }

    private fun mergePdfs(sourcePaths: List<String>, outputPath: String): String {
        val outDoc = PdfDocument()
        var outNum = 1
        try {
            for (path in sourcePaths) {
                openPfd(path).use { pfd ->
                    PdfRenderer(pfd).use { renderer ->
                        for (i in 0 until renderer.pageCount) {
                            appendRenderedPage(renderer, i, outDoc, outNum++, 0, 2f, null)
                        }
                    }
                }
            }
            val outFile = File(outputPath)
            outFile.parentFile?.mkdirs()
            FileOutputStream(outFile).use { fos -> outDoc.writeTo(fos) }
            return outFile.absolutePath
        } finally {
            outDoc.close()
        }
    }

    private fun splitPdf(sourcePath: String, outputDir: String, baseName: String): List<String> {
        val total = getPageCount(sourcePath)
        val created = mutableListOf<String>()
        File(outputDir).mkdirs()
        for (i in 0 until total) {
            val target = File(outputDir, "${baseName}_page_${i + 1}.pdf").absolutePath
            exportTransformedPdf(sourcePath, listOf(i), listOf(0), target)
            created.add(target)
        }
        return created
    }

    private fun compressPdf(
        sourcePath: String,
        outputPath: String,
        quality: Int,
        scale: Float,
    ): String {
        val outDoc = PdfDocument()
        try {
            openPfd(sourcePath).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    for (i in 0 until renderer.pageCount) {
                        appendRenderedPage(renderer, i, outDoc, i + 1, 0, scale, quality)
                    }
                }
            }
            val outFile = File(outputPath)
            outFile.parentFile?.mkdirs()
            FileOutputStream(outFile).use { fos -> outDoc.writeTo(fos) }
            return outFile.absolutePath
        } finally {
            outDoc.close()
        }
    }

    private fun imagesToPdf(imagePaths: List<String>, outputPath: String): String {
        require(imagePaths.isNotEmpty()) { "Select at least one image" }
        val outDoc = PdfDocument()
        try {
            var pageNo = 1
            for (rawPath in imagePaths) {
                val optsBounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                if (rawPath.startsWith("content://")) {
                    context.contentResolver.openInputStream(Uri.parse(rawPath))?.use {
                        BitmapFactory.decodeStream(it, null, optsBounds)
                    }
                } else {
                    BitmapFactory.decodeFile(rawPath, optsBounds)
                }
                val maxDim = max(optsBounds.outWidth, optsBounds.outHeight)
                var sample = 1
                while (maxDim / sample > 2048) sample *= 2

                val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sample }
                val bmp = if (rawPath.startsWith("content://")) {
                    context.contentResolver.openInputStream(Uri.parse(rawPath))?.use {
                        BitmapFactory.decodeStream(it, null, decodeOpts)
                    }
                } else {
                    BitmapFactory.decodeFile(rawPath, decodeOpts)
                } ?: continue

                val pageInfo = PdfDocument.PageInfo.Builder(
                    bmp.width.coerceAtLeast(1),
                    bmp.height.coerceAtLeast(1),
                    pageNo++,
                ).create()
                val page = outDoc.startPage(pageInfo)
                page.canvas.drawBitmap(bmp, 0f, 0f, null)
                outDoc.finishPage(page)
                bmp.recycle()
            }
            val outFile = File(outputPath)
            outFile.parentFile?.mkdirs()
            FileOutputStream(outFile).use { fos -> outDoc.writeTo(fos) }
            return outFile.absolutePath
        } finally {
            outDoc.close()
        }
    }
}
