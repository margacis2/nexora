package com.nexora.app

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.pdf.PdfDocument
import android.graphics.pdf.PdfRenderer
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

/**
 * Native Android PDF rendering and page manipulation using built-in
 * android.graphics.pdf.PdfRenderer and PdfDocument (zero native binary overhead).
 */
class PdfToolboxPlugin : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.nexora.app/pdf"
    }

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPageCount" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                runAsync(result) { getPageCount(path) }
            }
            "renderPage" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                val pageIndex = call.argument<Int>("pageIndex") ?: 0
                val targetWidth = call.argument<Int>("targetWidth") ?: 1080
                val rotation = call.argument<Int>("rotation") ?: 0
                runAsync(result) { renderPage(path, pageIndex, targetWidth, rotation) }
            }
            "searchText" -> {
                val path = call.argument<String>("path") ?: return result.error("ARGS", "Missing path", null)
                val query = call.argument<String>("query") ?: ""
                runAsync(result) { searchText(path, query) }
            }
            "exportTransformedPdf" -> {
                val sourcePath = call.argument<String>("sourcePath") ?: return result.error("ARGS", "Missing sourcePath", null)
                val pageIndices = call.argument<List<Int>>("pageIndices") ?: emptyList()
                val rotations = call.argument<List<Int>>("rotations") ?: emptyList()
                val outputPath = call.argument<String>("outputPath") ?: return result.error("ARGS", "Missing outputPath", null)
                runAsync(result) { exportTransformedPdf(sourcePath, pageIndices, rotations, outputPath) }
            }
            "mergePdfs" -> {
                val sourcePaths = call.argument<List<String>>("sourcePaths") ?: emptyList()
                val outputPath = call.argument<String>("outputPath") ?: return result.error("ARGS", "Missing outputPath", null)
                runAsync(result) { mergePdfs(sourcePaths, outputPath) }
            }
            "splitPdf" -> {
                val sourcePath = call.argument<String>("sourcePath") ?: return result.error("ARGS", "Missing sourcePath", null)
                val outputDir = call.argument<String>("outputDir") ?: return result.error("ARGS", "Missing outputDir", null)
                val baseName = call.argument<String>("baseName") ?: "split"
                runAsync(result) { splitPdf(sourcePath, outputDir, baseName) }
            }
            else -> result.notImplemented()
        }
    }

    private fun <T> runAsync(result: MethodChannel.Result, block: () -> T) {
        executor.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (e: Exception) {
                mainHandler.post { result.error("PDF_ERROR", e.message ?: "PDF operation failed", null) }
            }
        }
    }

    private fun getPageCount(path: String): Int {
        ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                return renderer.pageCount
            }
        }
    }

    private fun renderPage(path: String, pageIndex: Int, targetWidth: Int, rotation: Int): ByteArray {
        ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                require(pageIndex in 0 until renderer.pageCount) { "Page index out of bounds" }
                renderer.openPage(pageIndex).use { page ->
                    val safeWidth = targetWidth.coerceIn(240, 1800)
                    val scale = safeWidth.toFloat() / page.width.coerceAtLeast(1)
                    val height = (page.height * scale).toInt().coerceAtLeast(1)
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
                    finalBitmap.compress(Bitmap.CompressFormat.PNG, 95, out)
                    finalBitmap.recycle()
                    return out.toByteArray()
                }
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
        ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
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

    private fun exportTransformedPdf(
        sourcePath: String,
        pageIndices: List<Int>,
        rotations: List<Int>,
        outputPath: String
    ): String {
        val outDoc = PdfDocument()
        try {
            ParcelFileDescriptor.open(File(sourcePath), ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    pageIndices.forEachIndexed { outIndex, srcIndex ->
                        if (srcIndex !in 0 until renderer.pageCount) return@forEachIndexed
                        val rot = rotations.getOrElse(outIndex) { 0 } % 360
                        renderer.openPage(srcIndex).use { page ->
                            val renderScale = 2f
                            val w = (page.width * renderScale).toInt().coerceAtLeast(1)
                            val h = (page.height * renderScale).toInt().coerceAtLeast(1)
                            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
                            Canvas(bmp).drawColor(Color.WHITE)
                            page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)

                            val finalBmp = if (rot != 0) {
                                val m = Matrix().apply { postRotate(rot.toFloat()) }
                                val r = Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, m, true)
                                if (r != bmp) bmp.recycle()
                                r
                            } else bmp

                            val pageInfo = PdfDocument.PageInfo.Builder(
                                (finalBmp.width / renderScale).toInt().coerceAtLeast(1),
                                (finalBmp.height / renderScale).toInt().coerceAtLeast(1),
                                outIndex + 1
                            ).create()
                            val outPage = outDoc.startPage(pageInfo)
                            outPage.canvas.scale(1f / renderScale, 1f / renderScale)
                            outPage.canvas.drawBitmap(finalBmp, 0f, 0f, null)
                            outDoc.finishPage(outPage)
                            finalBmp.recycle()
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

    private fun mergePdfs(sourcePaths: List<String>, outputPath: String): String {
        val outDoc = PdfDocument()
        var outNum = 1
        try {
            for (path in sourcePaths) {
                ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                    PdfRenderer(pfd).use { renderer ->
                        for (i in 0 until renderer.pageCount) {
                            renderer.openPage(i).use { page ->
                                val renderScale = 2f
                                val w = (page.width * renderScale).toInt().coerceAtLeast(1)
                                val h = (page.height * renderScale).toInt().coerceAtLeast(1)
                                val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
                                Canvas(bmp).drawColor(Color.WHITE)
                                page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                                val pageInfo = PdfDocument.PageInfo.Builder(page.width, page.height, outNum++).create()
                                val outPage = outDoc.startPage(pageInfo)
                                outPage.canvas.scale(1f / renderScale, 1f / renderScale)
                                outPage.canvas.drawBitmap(bmp, 0f, 0f, null)
                                outDoc.finishPage(outPage)
                                bmp.recycle()
                            }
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
}
