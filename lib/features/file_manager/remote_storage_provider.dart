/// Documented extension point for future remote/network file systems
/// (FTP, SFTP, SMB, WebDAV).
///
/// Deliberately unimplemented in core NEXORA to avoid bundling heavy native
/// network-filesystem libraries into the main APK. Future optional module packs
/// can register implementations against [RemoteStorageRegistry].
enum RemoteProtocol {
  ftp,
  sftp,
  smb,
  webdav,
}

class RemoteEndpointConfig {
  const RemoteEndpointConfig({
    required this.id,
    required this.label,
    required this.protocol,
    required this.host,
    required this.port,
    this.basePath = '/',
  });

  final String id;
  final String label;
  final RemoteProtocol protocol;
  final String host;
  final int port;
  final String basePath;
}

class RemoteFileEntry {
  const RemoteFileEntry({
    required this.name,
    required this.remotePath,
    required this.isDirectory,
    required this.sizeBytes,
    required this.modifiedMs,
  });

  final String name;
  final String remotePath;
  final bool isDirectory;
  final int sizeBytes;
  final int modifiedMs;
}

/// Abstract extension interface that an external plugin/module pack must
/// implement before NEXORA enables network storage browsing.
abstract class RemoteStorageProvider {
  RemoteProtocol get protocol;

  Future<void> connect(RemoteEndpointConfig config);

  Future<List<RemoteFileEntry>> listDirectory(String remotePath);

  Future<void> downloadFile(String remotePath, String localDestPath);

  Future<void> uploadFile(String localSourcePath, String remoteDestPath);

  Future<void> disconnect();
}

/// Minimal in-memory registry tracking optional installed remote backends.
class RemoteStorageRegistry {
  final Map<RemoteProtocol, RemoteStorageProvider> _providers = {};

  void register(RemoteStorageProvider provider) {
    _providers[provider.protocol] = provider;
  }

  RemoteStorageProvider? providerFor(RemoteProtocol protocol) =>
      _providers[protocol];

  bool get hasAnyProvider => _providers.isNotEmpty;
}
