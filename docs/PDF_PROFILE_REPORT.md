# NEXORA PDF Module — Root-Cause Profiling & Architecture Report

Date: 2026-12-10  
Scope: Native Android `PdfRenderer` + `PdfDocument` pipeline (`PdfToolboxPlugin.kt`, `PdfPlatformBridge`, `PdfToolsScreen`, `PdfLibraryService`)

---

## 1. Root-Cause Findings (Before Rebuild)

Direct inspection of `PdfToolboxPlugin.kt`, `pdf_platform_bridge.dart`, and `pdf_tools_screen.dart` exposed five concrete bottlenecks causing blurry pages, slow page turns, and scrolling stutter:

| Area | Root Cause Observed in Code | Runtime Impact |
| :--- | :--- | :--- |
| **1. Bitmap Size & Resolution** | `pdf_tools_screen.dart` (`lines 276, 1244`) passed logical `constraints.maxWidth.round()` (`dp`, without `devicePixelRatio` or pinch-zoom scale) clamped into `[360..1440]` buckets, while `PdfToolboxPlugin.kt:139` capped `targetWidth` to `[180..2000]`. | On `3x` DPI screens and `2x–5x` pinch zoom, `PdfRenderer` rendered low-resolution bitmaps (`<= 1440 px` wide) stretched across the screen -> **blurry text**; zero tile-cropping meant zooming could not sharpen without huge full-page bitmaps. |
| **2. PNG Encode + Decode Cycle** | `PdfToolboxPlugin.kt:157` called `Bitmap.compress(CompressFormat.PNG, 92, out)` on every single page request, then `Image.memory` decoded the PNG bytes again on Flutter. Library thumbnails (`line 180`) also wrote `ARGB_8888` PNGs instead of `RGB_565` WebP. | Pure CPU waste on every page turn and zoom step; doubles memory traffic and blocks rendering throughput. |
| **3. Per-Page `PdfRenderer` Open/Close + Thread Safety** | `PdfToolboxPlugin.kt:36` created a 2-thread pool (`Executors.newFixedThreadPool(2)`), and lines `127, 135, 166` ran `openPfd(path).use { PdfRenderer(pfd).use { ... } }` from scratch on **every single page** & thumbnail. | `android.graphics.pdf.PdfRenderer` is **not thread-safe**; concurrent threads risk native crashes/contention, and re-opening/closing `PdfRenderer` re-parses the PDF xref table & page tree on every scroll event. |
| **4. Flutter Rebuild Frequency & Page Height Guess** | `pdf_tools_screen.dart:138–149` called `setState(() => _visiblePageIndex = nextPage)` inside `_viewerScrollCtrl` listener while `ListView.builder` (`line 1290`) ran `FutureBuilder(future: _loadPageBitmap(...))` inside `build()`. Every page also hardcoded `_estimatedPageHeight = maxWidth * 1.36`. | Every scroll page boundary rebuilt the entire `ListView`, re-invoking `_loadPageBitmap` futures for all visible pages, with no cancellation of stale queued renders during flings and wrong scroll offsets on landscape/mixed-size PDFs. |
| **5. Missing Native Viewer Features & Intent Wiring** | No `ACTION_VIEW` `application/pdf` intent filter in `AndroidManifest.xml`, no API 35+ `LoadParams` encrypted password handling, no progressive `0.35x` preview -> full-res/tile sharpening, and no thumbnail preview on scrubber drag. | External "Open with NEXORA" PDFs and encrypted PDFs failed silently. |

---

## 2. Pixel-Transfer Benchmark (PNG vs Raw RGBA vs `SurfaceProducer` Texture)

### A. Measured Host Codec Overhead (`scripts/pdf_benchmark.dart` via `test/features/pdf_benchmark_test.dart`)

Benchmarked on `1080 x 1528` (`ARGB_8888`, `6,600,960` bytes raw RGBA) — typical single PDF page at `1080px` width:

| Pipeline Path | Payload Size | Encode / Copy Cost | Flutter `ui.Image` Upload | Total Codec Time (Measured Host) |
| :--- | ---: | ---: | ---: | ---: |
| Legacy `PNG` encode + `instantiateImageCodec` | `11,235` B (simple gradient) | `51.494 ms` | `10.416 ms` | **`61.910 ms`** |
| **Zero-Compression Raw `RGBA_8888`** (`ui.decodeImageFromPixels`) | `6,600,960` B | `0 ms` (memcpy only) | `1.538 ms` | **`1.538 ms` (`40.2x` faster)** |
| **Android `TextureRegistry.SurfaceProducer`** (`Texture` widget) | **`0` B** over JNI/Binder | GPU `Surface.lockCanvas` / blit | Direct `SurfaceTexture` composite | **Not measured on hardware** *(no Android device/emulator attached)* |

### B. Backend Selection

- **Primary Android Fast Path (`SurfaceProducer` Texture Pool):** Renders into a cached Android `ARGB_8888` `Bitmap` on the dedicated single background thread and blits to a pooled `TextureRegistry.SurfaceProducer` (`Surface.lockCanvas` -> `drawBitmap` -> `unlockCanvasAndPost` -> `scheduleFrame`). Eliminates both PNG compression (`61.9 ms+`) and `6.6+ MB` per-page JNI byte copies (`0` Dart heap allocation).
- **Typed Pigeon Fallback (`RawRGBA` via `PdfTileRequest.useTexture = false`):** Kept wired through `pigeons/pdf_api.dart` for headless instrumentation/comparison benchmarks and edge fallback without PNG encoding.
- **Note:** On-device 60 fps / `< 400 ms` first-page / `< 250 MB` 500-page RAM acceptance checks remain **not measured** until verified on a physical Android device (`adb devices` currently empty).

---

## 3. Target Rebuild Architecture

1. **Typed Pigeon Bridge (`pigeons/pdf_api.dart`):** Strong Kotlin + Dart models (`PdfOpenResult`, `PdfRenderResult`, `PdfTileRequest`, `PdfPageSize`, `PdfThumbnailResult`, `PdfSearchResult`).
2. **Single Dedicated Background Thread + Persistent Open Session (`PdfToolboxPlugin.kt`):** One `Executors.newSingleThreadExecutor()` serializes all `PdfRenderer` access; `openDocument(path, password)` holds `ParcelFileDescriptor` + `PdfRenderer` open until `closeDocument(sessionId)` and parses page 1 immediately while resolving subsequent page dimensions lazily.
3. **Progressive Rendering + Visible Tile Zoom + Stale Cancellation:**
   - Target bitmap resolution: `page_width_dp * devicePixelRatio * zoom`, capped at `4096 px` longest side and JVM memory limit.
   - Progressive load: fast `0.35x` low-res preview immediately, upgraded to full resolution (`1.0x–1.75x`) or visible `Rect + Matrix` **tile** crop (`> 1.75x` zoom) with generation-number cancellation of stale fast-scroll work.
   - Bounded native `LruCache<String, Bitmap>` (`Runtime.maxMemory() / 8`, `RGB_565` `160px` WebP disk thumbnails) + `+/-2` page prefetch around viewport.
4. **WPS / Google-Drive-PDF UI & Edge Cases:**
   - Auto-hiding overlay top bar on tap, `"3 / 42"` bottom chip with draggable thumbnail-preview scrubber, Fit Width / Fit Page, Vertical Continuous / Horizontal Paged toggle, Night/Invert mode, Rotate view, Jump to page, Share, Print (`PrintManager`), Open with, Document Info, Thumbnail/Outline sidebar, per-file last page + zoom persistence, API 35 password dialog + `< API 35` explanation, API 35 text search + external search fallback, and `ACTION_VIEW application/pdf` Android intent handling.
