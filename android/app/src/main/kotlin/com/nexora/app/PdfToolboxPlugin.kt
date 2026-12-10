package com.nexora.app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Rect
import android.graphics.pdf.PdfDocument
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.util.LruCache
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.view.TextureRegistry
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicLong
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * High-performance native Android PDF engine backed strictly by `PdfRenderer` +
 * `PdfDocument` (0 B external PDFium binary).
 *
 * Key optimizations over the legacy implementation:
 * - Single dedicated background thread serializing non-thread-safe `PdfRenderer`
 * - Keeps `ParcelFileDescriptor` + `PdfRenderer` open per document session
 * - Lazy per-page dimension parsing & zero PNG encode/decode on page renders
 * - Dual pixel transport via `TextureRegistry.SurfaceProducer` (0 JNI byte copy)
 *   or uncompressed raw RGBA bytes (`PdfTileRequest.useTexture`)
 * - Tile-cropped zoomed renders (`Rect` + `Matrix`) capped <= 4096 px
 * - Memory-bounded LRU cache (~1/8 JVM heap) + generation cancellation on fling
 */
class PdfToolboxPlugin(
    private val context: Context,
    private val textureRegistry: TextureRegistry? = null,
) : PdfHostApi {

    companion object {
        const val MAX_RENDER_SIDE_PX = 4096
        const val MAX_THUMB_SIDE_PX = 180
    }

    private data class ActiveDocument(
        val sessionId: String,
        val path: String,
        val pfd: ParcelFileDescriptor,
        val renderer: PdfRenderer,
        val pageSizes: ConcurrentHashMap<Int, PdfPageSize> = ConcurrentHashMap(),
    )

    private val pdfExecutor = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "NexoraPdfWorker").apply { isDaemon = true }
    }
    private val pdfDispatcher: CoroutineDispatcher = pdfExecutor.asCoroutineDispatcher()

    private val openSessions = ConcurrentHashMap<String, ActiveDocument>()
    private val slotGenerations = ConcurrentHashMap<Long, AtomicLong>()
    private val surfaceProducers = ConcurrentHashMap<Long, TextureRegistry.SurfaceProducer>()

    private val maxCacheBytes: Int =
        ((Runtime.getRuntime().maxMemory() / 8L).coerceIn(16L * 1024L * 1024L, 96L * 1024L * 1024L)).toInt()

    private val bitmapCache = object : LruCache<String, Bitmap>(maxCacheBytes) {
        override fun sizeOf(key: String, value: Bitmap): Int = value.allocationByteCount.coerceAtLeast(1)
    }

    fun register(messenger: BinaryMessenger) {
        PdfHostApi.setUp(messenger, this)
    }

    fun dispose() {
        pdfExecutor.execute {
            for (doc in openSessions.values) {
                runCatching { doc.renderer.close() }
                runCatching { doc.pfd.close() }
            }
            openSessions.clear()
            bitmapCache.evictAll()
        }
        for (producer in surfaceProducers.values) {
            runCatching { producer.release() }
        }
        surfaceProducers.clear()
        pdfExecutor.shutdown()
    }

    private fun openPfd(path: String): ParcelFileDescriptor {
        return if (path.startsWith("content://")) {
            context.contentResolver.openFileDescriptor(Uri.parse(path), "r")
                ?: throw IllegalStateException("Cannot open content URI: $path")
        } else {
            val f = File(path)
            if (!f.exists()) throw IllegalStateException("File not found: $path")
            ParcelFileDescriptor.open(f, ParcelFileDescriptor.MODE_READ_ONLY)
        }
    }

    private fun createPdfRenderer(pfd: ParcelFileDescriptor, password: String?): PdfRenderer {
        if (Build.VERSION.SDK_INT >= 35 && !password.isNullOrEmpty()) {
            val params = android.graphics.pdf.LoadParams.Builder()
                .setPassword(password)
                .build()
            return PdfRenderer(pfd, params)
        }
        return PdfRenderer(pfd)
    }

    override suspend fun openDocument(path: String, password: String?): PdfOpenResult {
        return withContext(pdfDispatcher) {
            var pfd: ParcelFileDescriptor? = null
            try {
                pfd = openPfd(path)
                val renderer = createPdfRenderer(pfd, password)
                val pageCount = renderer.pageCount
                val pageSizes = ConcurrentHashMap<Int, PdfPageSize>()
                var firstSize: PdfPageSize? = null
                if (pageCount > 0) {
                    renderer.openPage(0).use { p0 ->
                        val sz = PdfPageSize(p0.width.toDouble(), p0.height.toDouble())
                        pageSizes[0] = sz
                        firstSize = sz
                    }
                }
                val sessionId = UUID.randomUUID().toString()
                openSessions[sessionId] = ActiveDocument(sessionId, path, pfd, renderer, pageSizes)
                PdfOpenResult(
                    sessionId = sessionId,
                    pageCount = pageCount.toLong(),
                    firstPageSize = firstSize,
                    isEncrypted = false,
                    requiresPassword = false,
                    errorMessage = null,
                )
            } catch (sec: SecurityException) {
                runCatching { pfd?.close() }
                val api35Hint = if (Build.VERSION.SDK_INT >= 35) {
                    "This PDF is password-protected or password was incorrect."
                } else {
                    "Encrypted PDFs require Android 15 (API 35+) for PdfRenderer password support. Use 'Open with' for an external PDF reader."
                }
                PdfOpenResult(
                    sessionId = "",
                    pageCount = 0,
                    firstPageSize = null,
                    isEncrypted = true,
                    requiresPassword = true,
                    errorMessage = sec.message ?: api35Hint,
                )
            } catch (e: Exception) {
                runCatching { pfd?.close() }
                PdfOpenResult(
                    sessionId = "",
                    pageCount = 0,
                    firstPageSize = null,
                    isEncrypted = false,
                    requiresPassword = false,
                    errorMessage = e.message ?: "Unable to parse PDF file",
                )
            }
        }
    }

    override fun closeDocument(sessionId: String) {
        val doc = openSessions.remove(sessionId) ?: return
        pdfExecutor.execute {
            runCatching { doc.renderer.close() }
            runCatching { doc.pfd.close() }
        }
    }

    override suspend fun getPageSize(sessionId: String, pageIndex: Long): PdfPageSize {
        val idx = pageIndex.toInt()
        return withContext(pdfDispatcher) {
            val doc = openSessions[sessionId]
                ?: throw IllegalStateException("PDF session closed: $sessionId")
            doc.pageSizes[idx]?.let { return@withContext it }
            require(idx in 0 until doc.renderer.pageCount) { "Page index out of bounds: $idx" }
            doc.renderer.openPage(idx).use { page ->
                val sz = PdfPageSize(page.width.toDouble(), page.height.toDouble())
                doc.pageSizes[idx] = sz
                sz
            }
        }
    }

    override fun cancelSlotRenders(sessionId: String, slotId: Long, minGeneration: Long) {
        val tracker = slotGenerations.computeIfAbsent(slotId) { AtomicLong(0L) }
        tracker.updateAndGet { prev -> max(prev, minGeneration) }
    }

    override fun releaseTextureSlot(slotId: Long) {
        slotGenerations.remove(slotId)
        val producer = surfaceProducers.remove(slotId) ?: return
        runCatching { producer.release() }
    }

    override fun clearMemoryCache() {
        bitmapCache.evictAll()
    }

    override suspend fun renderPage(request: PdfTileRequest): PdfRenderResult {
        val latestGen = slotGenerations.computeIfAbsent(request.slotId) { AtomicLong(0L) }
        latestGen.updateAndGet { prev -> max(prev, request.generation) }

        val bmp = withContext<Bitmap?>(pdfDispatcher) {
            if (request.generation < latestGen.get()) {
                return@withContext null
            }
            val doc = openSessions[request.sessionId]
                ?: return@withContext null
            val pageIdx = request.pageIndex.toInt()
            if (pageIdx !in 0 until doc.renderer.pageCount) {
                return@withContext null
            }

            val reqW = request.targetWidthPx.toInt().coerceIn(64, MAX_RENDER_SIDE_PX)
            val reqH = request.targetHeightPx.toInt().coerceIn(64, MAX_RENDER_SIDE_PX)
            val rot = ((request.rotationDeg.toInt() % 360) + 360) % 360
            val cl = (request.cropLeft * 1000).roundToInt()
            val ct = (request.cropTop * 1000).roundToInt()
            val cr = (request.cropRight * 1000).roundToInt()
            val cb = (request.cropBottom * 1000).roundToInt()
            val cacheKey = "${doc.path}#$pageIdx@$rot@${reqW}x$reqH#$cl,$ct,$cr,$cb"

            bitmapCache.get(cacheKey)?.let { cached ->
                return@withContext cached
            }

            if (request.generation < latestGen.get()) {
                return@withContext null
            }

            doc.renderer.openPage(pageIdx).use { page ->
                val pageW = page.width.coerceAtLeast(1)
                val pageH = page.height.coerceAtLeast(1)
                doc.pageSizes.putIfAbsent(pageIdx, PdfPageSize(pageW.toDouble(), pageH.toDouble()))

                val swapAxes = rot == 90 || rot == 270
                val rotPageW = if (swapAxes) pageH.toFloat() else pageW.toFloat()
                val rotPageH = if (swapAxes) pageW.toFloat() else pageH.toFloat()

                val cropW = (request.cropRight - request.cropLeft).coerceIn(0.05, 1.0)
                val cropH = (request.cropBottom - request.cropTop).coerceIn(0.05, 1.0)

                // Memory-safe cap so a huge blueprint cannot trigger OOM (> half of cache budget)
                var outW = reqW
                var outH = reqH
                val maxSingleBitmapBytes = (maxCacheBytes / 2).coerceAtLeast(4 * 1024 * 1024)
                while (outW.toLong() * outH.toLong() * 4L > maxSingleBitmapBytes && outW > 256 && outH > 256) {
                    outW = (outW * 0.8f).roundToInt()
                    outH = (outH * 0.8f).roundToInt()
                }

                val bitmap = try {
                    Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
                } catch (_: OutOfMemoryError) {
                    bitmapCache.evictAll()
                    Bitmap.createBitmap(
                        max(128, outW / 2),
                        max(128, outH / 2),
                        Bitmap.Config.ARGB_8888,
                    )
                }
                bitmap.eraseColor(Color.WHITE)

                val bw = bitmap.width.toFloat()
                val bh = bitmap.height.toFloat()
                val fullVirtualW = (bw / cropW).toFloat()
                val fullVirtualH = (bh / cropH).toFloat()

                val matrix = Matrix().apply {
                    if (rot != 0) {
                        postTranslate(-pageW / 2f, -pageH / 2f)
                        postRotate(rot.toFloat())
                        postTranslate(rotPageW / 2f, rotPageH / 2f)
                    }
                    postScale(fullVirtualW / rotPageW, fullVirtualH / rotPageH)
                    postTranslate(
                        -(request.cropLeft.toFloat() * fullVirtualW),
                        -(request.cropTop.toFloat() * fullVirtualH),
                    )
                }

                val clip = Rect(0, 0, bitmap.width, bitmap.height)
                page.render(bitmap, clip, matrix, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)

                if (request.generation < latestGen.get()) {
                    // Cache result anyway for nearby back-scroll reuse
                    bitmapCache.put(cacheKey, bitmap)
                    return@withContext null
                }

                bitmapCache.put(cacheKey, bitmap)
                bitmap
            }
        } ?: return PdfRenderResult(0, 0, null, null, cancelled = true)

        if (request.generation < latestGen.get()) {
            return PdfRenderResult(0, 0, null, null, cancelled = true)
        }

        // Fast Path A: Flutter Texture (TextureRegistry.SurfaceProducer, 0 JNI byte copy)
        val registry = textureRegistry
        if (request.useTexture && registry != null) {
            return withContext(Dispatchers.Main) {
                if (request.generation < latestGen.get()) {
                    return@withContext PdfRenderResult(0, 0, null, null, cancelled = true)
                }
                val producer = surfaceProducers.computeIfAbsent(request.slotId) {
                    registry.createSurfaceProducer()
                }
                if (producer.width != bmp.width || producer.height != bmp.height) {
                    producer.setSize(bmp.width, bmp.height)
                }
                val surface = producer.surface
                val canvas = surface.lockCanvas(null)
                try {
                    canvas.drawColor(Color.WHITE)
                    canvas.drawBitmap(bmp, 0f, 0f, null)
                } finally {
                    surface.unlockCanvasAndPost(canvas)
                }
                producer.scheduleFrame()
                PdfRenderResult(
                    width = bmp.width.toLong(),
                    height = bmp.height.toLong(),
                    rgbaBytes = null,
                    textureId = producer.id(),
                    cancelled = false,
                )
            }
        }

        // Path B: Uncompressed Raw RGBA bytes (no PNG encode/decode overhead)
        val rgba = withContext(Dispatchers.Default) {
            val buf = ByteBuffer.allocate(bmp.byteCount)
            bmp.copyPixelsToBuffer(buf)
            buf.array()
        }
        return PdfRenderResult(
            width = bmp.width.toLong(),
            height = bmp.height.toLong(),
            rgbaBytes = rgba,
            textureId = null,
            cancelled = false,
        )
    }

    override suspend fun renderThumbnail(
        path: String,
        outputPath: String,
        maxWidth: Long,
    ): PdfThumbnailResult {
        return withContext(pdfDispatcher) {
            openPfd(path).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    val count = renderer.pageCount
                    val outFile = File(outputPath)
                    outFile.parentFile?.mkdirs()
                    if (!outFile.exists() && count > 0) {
                        renderer.openPage(0).use { page ->
                            val safeW = maxWidth.toInt().coerceIn(96, MAX_THUMB_SIDE_PX)
                            val scale = safeW.toFloat() / page.width.coerceAtLeast(1)
                            val safeH = (page.height * scale).roundToInt().coerceAtLeast(1)
                            val bmp = Bitmap.createBitmap(safeW, safeH, Bitmap.Config.RGB_565)
                            bmp.eraseColor(Color.WHITE)
                            page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                            FileOutputStream(outFile).use { fos ->
                                val fmt = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                                    Bitmap.CompressFormat.WEBP_LOSSY
                                } else {
                                    @Suppress("DEPRECATION")
                                    Bitmap.CompressFormat.WEBP
                                }
                                bmp.compress(fmt, 80, fos)
                            }
                            bmp.recycle()
                        }
                    }
                    PdfThumbnailResult(
                        pageCount = count.toLong(),
                        thumbnailPath = outFile.absolutePath,
                    )
                }
            }
        }
    }

    override suspend fun searchText(
        path: String,
        query: String,
        password: String?,
    ): PdfSearchResult {
        return withContext(pdfDispatcher) {
            if (Build.VERSION.SDK_INT < 35) {
                return@withContext PdfSearchResult(supported = false, matchingPages = emptyList())
            }
            val needle = query.trim().lowercase()
            if (needle.isEmpty()) {
                return@withContext PdfSearchResult(supported = true, matchingPages = emptyList())
            }
            val matches = mutableListOf<Long>()
            openPfd(path).use { pfd ->
                createPdfRenderer(pfd, password).use { renderer ->
                    for (i in 0 until renderer.pageCount) {
                        renderer.openPage(i).use { page ->
                            val text = page.textContents.joinToString(" ") { it.text }.lowercase()
                            if (text.contains(needle)) {
                                matches.add(i.toLong())
                            }
                        }
                    }
                }
            }
            PdfSearchResult(supported = true, matchingPages = matches)
        }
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
            val w = (page.width * renderScale).toInt().coerceIn(1, MAX_RENDER_SIDE_PX)
            val h = (page.height * renderScale).toInt().coerceIn(1, MAX_RENDER_SIDE_PX)
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            bmp.eraseColor(Color.WHITE)
            page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)

            val rot = ((rotationDeg % 360) + 360) % 360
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

    override suspend fun exportTransformedPdf(
        sourcePath: String,
        pageIndices: List<Long>,
        rotations: List<Long>,
        outputPath: String,
    ): String {
        return withContext(pdfDispatcher) {
            val outDoc = PdfDocument()
            try {
                openPfd(sourcePath).use { pfd ->
                    PdfRenderer(pfd).use { renderer ->
                        pageIndices.forEachIndexed { outIndex, srcIndexLong ->
                            val srcIndex = srcIndexLong.toInt()
                            if (srcIndex !in 0 until renderer.pageCount) return@forEachIndexed
                            val rot = rotations.getOrElse(outIndex) { 0L }.toInt()
                            appendRenderedPage(renderer, srcIndex, outDoc, outIndex + 1, rot, 2f, null)
                        }
                    }
                }
                val outFile = File(outputPath)
                outFile.parentFile?.mkdirs()
                FileOutputStream(outFile).use { fos -> outDoc.writeTo(fos) }
                outFile.absolutePath
            } finally {
                outDoc.close()
            }
        }
    }

    override suspend fun mergePdfs(sourcePaths: List<String>, outputPath: String): String {
        return withContext(pdfDispatcher) {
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
                outFile.absolutePath
            } finally {
                outDoc.close()
            }
        }
    }

    override suspend fun splitPdf(
        sourcePath: String,
        outputDir: String,
        baseName: String,
    ): List<String> {
        return withContext(pdfDispatcher) {
            val created = mutableListOf<String>()
            File(outputDir).mkdirs()
            openPfd(sourcePath).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    for (i in 0 until renderer.pageCount) {
                        val target = File(outputDir, "${baseName}_page_${i + 1}.pdf")
                        val outDoc = PdfDocument()
                        try {
                            appendRenderedPage(renderer, i, outDoc, 1, 0, 2f, null)
                            FileOutputStream(target).use { fos -> outDoc.writeTo(fos) }
                            created.add(target.absolutePath)
                        } finally {
                            outDoc.close()
                        }
                    }
                }
            }
            created
        }
    }

    override suspend fun compressPdf(
        sourcePath: String,
        outputPath: String,
        quality: Long,
        scale: Double,
    ): String {
        return withContext(pdfDispatcher) {
            val q = quality.toInt().coerceIn(25, 95)
            val s = scale.toFloat().coerceIn(0.6f, 2.0f)
            val outDoc = PdfDocument()
            try {
                openPfd(sourcePath).use { pfd ->
                    PdfRenderer(pfd).use { renderer ->
                        for (i in 0 until renderer.pageCount) {
                            appendRenderedPage(renderer, i, outDoc, i + 1, 0, s, q)
                        }
                    }
                }
                val outFile = File(outputPath)
                outFile.parentFile?.mkdirs()
                FileOutputStream(outFile).use { fos -> outDoc.writeTo(fos) }
                outFile.absolutePath
            } finally {
                outDoc.close()
            }
        }
    }

    override suspend fun imagesToPdf(imagePaths: List<String>, outputPath: String): String {
        return withContext(pdfDispatcher) {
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
                outFile.absolutePath
            } finally {
                outDoc.close()
            }
        }
    }
}
