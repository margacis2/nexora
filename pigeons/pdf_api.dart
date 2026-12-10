import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/android/pdf_api.g.dart',
    kotlinOut: 'android/app/src/main/kotlin/com/nexora/app/PdfApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.nexora.app'),
  ),
)
class PdfPageSize {
  PdfPageSize({required this.widthPt, required this.heightPt});
  double widthPt;
  double heightPt;
}

class PdfOpenResult {
  PdfOpenResult({
    required this.sessionId,
    required this.pageCount,
    this.firstPageSize,
    required this.isEncrypted,
    required this.requiresPassword,
    this.errorMessage,
  });

  String sessionId;
  int pageCount;
  PdfPageSize? firstPageSize;
  bool isEncrypted;
  bool requiresPassword;
  String? errorMessage;
}

class PdfTileRequest {
  PdfTileRequest({
    required this.sessionId,
    required this.slotId,
    required this.pageIndex,
    required this.targetWidthPx,
    required this.targetHeightPx,
    required this.rotationDeg,
    required this.cropLeft,
    required this.cropTop,
    required this.cropRight,
    required this.cropBottom,
    required this.generation,
    required this.useTexture,
  });

  String sessionId;
  int slotId;
  int pageIndex;
  int targetWidthPx;
  int targetHeightPx;
  int rotationDeg;
  double cropLeft;
  double cropTop;
  double cropRight;
  double cropBottom;
  int generation;
  bool useTexture;
}

class PdfRenderResult {
  PdfRenderResult({
    required this.width,
    required this.height,
    this.rgbaBytes,
    this.textureId,
    required this.cancelled,
  });

  int width;
  int height;
  Uint8List? rgbaBytes;
  int? textureId;
  bool cancelled;
}

class PdfThumbnailResult {
  PdfThumbnailResult({
    required this.pageCount,
    required this.thumbnailPath,
  });

  int pageCount;
  String thumbnailPath;
}

class PdfSearchResult {
  PdfSearchResult({
    required this.supported,
    required this.matchingPages,
  });

  bool supported;
  List<int> matchingPages;
}

@HostApi()
abstract class PdfHostApi {
  @async
  PdfOpenResult openDocument(String path, String? password);

  void closeDocument(String sessionId);

  @async
  PdfPageSize getPageSize(String sessionId, int pageIndex);

  @async
  PdfRenderResult renderPage(PdfTileRequest request);

  void cancelSlotRenders(String sessionId, int slotId, int minGeneration);

  void releaseTextureSlot(int slotId);

  @async
  PdfThumbnailResult renderThumbnail(
    String path,
    String outputPath,
    int maxWidth,
  );

  @async
  PdfSearchResult searchText(String path, String query, String? password);

  @async
  String exportTransformedPdf(
    String sourcePath,
    List<int> pageIndices,
    List<int> rotations,
    String outputPath,
  );

  @async
  String mergePdfs(List<String> sourcePaths, String outputPath);

  @async
  List<String> splitPdf(
    String sourcePath,
    String outputDir,
    String baseName,
  );

  @async
  String compressPdf(
    String sourcePath,
    String outputPath,
    int quality,
    double scale,
  );

  @async
  String imagesToPdf(List<String> imagePaths, String outputPath);

  void clearMemoryCache();
}
