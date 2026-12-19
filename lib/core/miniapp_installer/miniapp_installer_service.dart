import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../database/app_database.dart';
import '../logging/nexora_logger.dart';
import '../security/security_service.dart';
import 'miniapp_manifest.dart';

/// Exception thrown when a `.nexora` package fails integrity, safety,
/// manifest validation, or extraction constraints.
class MiniAppInstallException implements Exception {
  const MiniAppInstallException(this.message);
  final String message;

  @override
  String toString() => 'MiniAppInstallException: $message';
}

/// Summary returned by pre-install package inspection before writing files.
class MiniAppPackageInspection {
  const MiniAppPackageInspection({
    required this.manifest,
    required this.sha256Hex,
    required this.packageBytesCount,
    required this.totalUncompressedBytes,
    required this.isSignedAndTrusted,
  });

  final MiniAppManifest manifest;
  final String sha256Hex;
  final int packageBytesCount;
  final int totalUncompressedBytes;
  final bool isSignedAndTrusted;
}

/// Manages `.nexora` package verification, path-traversal-safe ZIP extraction,
/// atomic installation, updates, rollback, enable/disable, uninstall, and logs.
class MiniAppInstallerService {
  MiniAppInstallerService({
    required AppDatabase database,
    required SecurityService securityService,
    required this.storageRootProvider,
    this.trustedPublicKeysBase64 = const [],
  })  : _db = database,
        _security = securityService;

  final AppDatabase _db;
  final SecurityService _security;
  final Future<Directory> Function() storageRootProvider;
  final List<String> trustedPublicKeysBase64;

  static const int maxArchiveEntries = 500;
  static const int maxSingleFileBytes = 10 * 1024 * 1024;
  static const int maxTotalExtractedBytes = 30 * 1024 * 1024;

  /// Validates and installs (or updates) a `.nexora` package from raw [packageBytes].
  ///
  /// When [expectedSha256] is provided, installation fails closed before any
  /// extraction if the computed digest does not match.
  Future<InstalledMiniApp> installFromBytes({
    required Uint8List packageBytes,
    String? expectedSha256,
    String? sourceUrl,
    bool requireSignatureIfKeyConfigured = false,
  }) async {
    final actualSha = _security.sha256Hex(packageBytes);
    if (expectedSha256 != null &&
        expectedSha256.trim().isNotEmpty &&
        actualSha.toLowerCase() != expectedSha256.trim().toLowerCase()) {
      await _logInstall(
        appId: 'unknown',
        action: 'install',
        version: '0.0.0',
        success: false,
        message: 'SHA-256 mismatch: expected $expectedSha256, got $actualSha',
      );
      throw const MiniAppInstallException(
        'Package integrity check failed (SHA-256 mismatch).',
      );
    }

    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(packageBytes);
    } catch (e) {
      throw MiniAppInstallException('Invalid .nexora ZIP archive: $e');
    }

    if (archive.files.length > maxArchiveEntries) {
      throw const MiniAppInstallException(
        'Archive exceeds maximum entry limit ($maxArchiveEntries).',
      );
    }

    // 1. Inspect every ZIP entry in memory before writing to disk.
    ArchiveFile? manifestArchiveFile;
    final safeEntries = <(String normalizedPath, List<int> data)>[];
    var totalUncompressed = 0;

    for (final entry in archive.files) {
      if (entry.isSymbolicLink) {
        throw MiniAppInstallException(
          'Symbolic links are forbidden in .nexora packages (${entry.name}).',
        );
      }
      if (!entry.isFile) continue;

      final normalized = _normalizeAndValidateEntryPath(entry.name);
      final data = entry.content as List<int>;
      if (data.length > maxSingleFileBytes) {
        throw MiniAppInstallException(
          'Entry "$normalized" exceeds maximum single file size limit.',
        );
      }
      totalUncompressed += data.length;
      if (totalUncompressed > maxTotalExtractedBytes) {
        throw const MiniAppInstallException(
          'Extracted package size exceeds 30 MB safety limit.',
        );
      }
      if (normalized == 'manifest.json') {
        manifestArchiveFile = entry;
      }
      safeEntries.add((normalized, data));
    }

    if (manifestArchiveFile == null) {
      throw const MiniAppInstallException(
        'Package is missing required manifest.json at archive root.',
      );
    }

    final MiniAppManifest manifest;
    try {
      manifest = MiniAppManifest.parseJson(
        utf8.decode(manifestArchiveFile.content as List<int>),
      );
    } catch (e) {
      throw MiniAppInstallException('Manifest validation failed: $e');
    }

    // 2. Verify optional Ed25519 signature when configured/present.
    if (manifest.signature != null &&
        manifest.signature!.isNotEmpty &&
        trustedPublicKeysBase64.isNotEmpty) {
      final signedMessage =
          utf8.encode('${manifest.id}@${manifest.version}:$actualSha');
      var verified = false;
      for (final pubKey in trustedPublicKeysBase64) {
        if (await _security.verifyEd25519Signature(
          messageBytes: signedMessage,
          signatureBase64: manifest.signature!,
          publicKeyBase64: pubKey,
        )) {
          verified = true;
          break;
        }
      }
      if (!verified) {
        await _logInstall(
          appId: manifest.id,
          action: 'install',
          version: manifest.version,
          success: false,
          message: 'Digital signature verification failed.',
        );
        throw const MiniAppInstallException(
          'Digital signature verification failed.',
        );
      }
    } else if (requireSignatureIfKeyConfigured &&
        trustedPublicKeysBase64.isNotEmpty) {
      throw const MiniAppInstallException(
        'Trusted signature required by policy but missing in manifest.',
      );
    }

    // 3. Verify declared assets exist for each mini-app type & enforce inject size caps.
    if (manifest.type.isStaticLocal) {
      final normalizedEntry =
          _normalizeAndValidateEntryPath(manifest.entry);
      final hasEntry = safeEntries.any((e) => e.$1 == normalizedEntry);
      if (!hasEntry) {
        throw MiniAppInstallException(
          'Manifest entry "${manifest.entry}" not found inside package.',
        );
      }
    }
    final optionalAssets = <String>[
      ...manifest.injectCssFiles,
      ...manifest.injectJsFiles,
    ];
    for (final optionalAsset in optionalAssets) {
      if (optionalAsset.isNotEmpty) {
        final normalizedAsset = _normalizeAndValidateEntryPath(optionalAsset);
        final found = safeEntries.where((e) => e.$1 == normalizedAsset).toList();
        if (found.isEmpty) {
          throw MiniAppInstallException(
            'Manifest injected asset "$optionalAsset" not found inside package.',
          );
        }
        if (found.first.$2.length > MiniAppManifest.maxInjectAssetBytes) {
          throw MiniAppInstallException(
            'Injected asset "$optionalAsset" exceeds ${MiniAppManifest.maxInjectAssetBytes} bytes limit.',
          );
        }
      }
    }

    final rootDir = await storageRootProvider();
    final appBaseDir = Directory(p.join(rootDir.path, 'miniapps', manifest.id));
    await appBaseDir.create(recursive: true);

    final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final stagingDir = Directory(p.join(appBaseDir.path, 'staging_$stamp'));
    final activeDir = Directory(p.join(appBaseDir.path, 'v_${manifest.version}_$stamp'));

    try {
      await stagingDir.create(recursive: true);
      final canonicalRoot = p.canonicalize(stagingDir.path);
      for (final (relPath, data) in safeEntries) {
        final targetPath = p.canonicalize(p.join(canonicalRoot, relPath));
        if (!p.isWithin(canonicalRoot, targetPath)) {
          throw MiniAppInstallException(
            'Path traversal blocked during extraction: $relPath',
          );
        }
        final outFile = File(targetPath);
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(data, flush: true);
      }

      await stagingDir.rename(activeDir.path);

      final existing = await (_db.select(_db.installedMiniApps)
            ..where((t) => t.id.equals(manifest.id)))
          .getSingleOrNull();

      String? backupPath;
      String? previousVersion;
      if (existing != null) {
        previousVersion = existing.version;
        final oldDir = Directory(existing.installPath);
        if (oldDir.existsSync()) {
          final targetBackup =
              Directory(p.join(appBaseDir.path, 'backup_${existing.version}'));
          if (targetBackup.existsSync()) {
            await targetBackup.delete(recursive: true);
          }
          await oldDir.rename(targetBackup.path);
          backupPath = targetBackup.path;
        }
        if (existing.backupPath != null &&
            existing.backupPath != backupPath) {
          final staleBackup = Directory(existing.backupPath!);
          if (staleBackup.existsSync()) {
            await staleBackup.delete(recursive: true);
          }
        }
      }

      final now = DateTime.now().toUtc();
      final iconFullPath = manifest.icon == null
          ? null
          : p.join(activeDir.path, manifest.icon!);

      await _db.into(_db.installedMiniApps).insertOnConflictUpdate(
        InstalledMiniAppsCompanion.insert(
          id: manifest.id,
          name: manifest.name,
          version: manifest.version,
          previousVersion: Value(previousVersion),
          developer: manifest.developer,
          description: manifest.description,
          type: manifest.type.serializedName,
          entry: manifest.entry,
          minimumHostVersion: manifest.minimumHostVersion,
          permissionsJson: Value(jsonEncode(manifest.permissions)),
          networkAllowed: Value(manifest.network),
          offlineCapable: Value(manifest.offline),
          iconPath: Value(iconFullPath),
          license: manifest.license,
          installPath: activeDir.path,
          backupPath: Value(backupPath),
          sha256: actualSha,
          sourceUrl: Value(sourceUrl),
          manifestJson: Value(jsonEncode(manifest.toJson())),
          isEnabled: const Value(true),
          installedAt: existing?.installedAt ?? now,
          updatedAt: now,
        ),
      );

      final actionName = existing == null ? 'install' : 'update';
      await _logInstall(
        appId: manifest.id,
        action: actionName,
        version: manifest.version,
        success: true,
        message: existing == null
            ? 'Installed ${manifest.name} v${manifest.version}'
            : 'Updated from v${existing.version} to v${manifest.version}',
      );

      final saved = await (_db.select(_db.installedMiniApps)
            ..where((t) => t.id.equals(manifest.id)))
          .getSingle();
      return saved;
    } catch (e) {
      if (stagingDir.existsSync()) {
        await stagingDir.delete(recursive: true);
      }
      if (activeDir.existsSync()) {
        await activeDir.delete(recursive: true);
      }
      NexoraLogger.error('MiniAppInstaller', 'Install failed for ${manifest.id}', e);
      rethrow;
    }
  }

  /// Registers a remote/external mini-app entry directly from a validated descriptor
  /// (e.g. Type C external web/app integration with no ZIP payload).
  Future<InstalledMiniApp> installExternalDescriptor({
    required String id,
    required String name,
    required String version,
    required String developer,
    required String description,
    required String entryUrl,
    required String license,
    List<String> permissions = const ['navigation'],
    String? sourceUrl,
  }) async {
    final manifestJson = jsonEncode({
      'id': id,
      'name': name,
      'version': version,
      'developer': developer,
      'description': description,
      'type': 'external',
      'entry': entryUrl,
      'minimumHostVersion': '0.1.0',
      'permissions': permissions,
      'network': true,
      'offline': false,
      'license': license,
    });
    final manifest = MiniAppManifest.parseJson(manifestJson);
    final rootDir = await storageRootProvider();
    final extDir = Directory(p.join(rootDir.path, 'miniapps', manifest.id));
    await extDir.create(recursive: true);

    final now = DateTime.now().toUtc();
    await _db.into(_db.installedMiniApps).insertOnConflictUpdate(
      InstalledMiniAppsCompanion.insert(
        id: manifest.id,
        name: manifest.name,
        version: manifest.version,
        developer: manifest.developer,
        description: manifest.description,
        type: manifest.type.name,
        entry: manifest.entry,
        minimumHostVersion: manifest.minimumHostVersion,
        permissionsJson: Value(jsonEncode(manifest.permissions)),
        networkAllowed: const Value(true),
        offlineCapable: const Value(false),
        license: manifest.license,
        installPath: extDir.path,
        sha256: _security.sha256Hex(utf8.encode(manifestJson)),
        sourceUrl: Value(sourceUrl ?? entryUrl),
        manifestJson: Value(manifestJson),
        isEnabled: const Value(true),
        installedAt: now,
        updatedAt: now,
      ),
    );
    await _logInstall(
      appId: manifest.id,
      action: 'install_external',
      version: manifest.version,
      success: true,
      message: 'Registered external mini-app $name',
    );
    return (_db.select(_db.installedMiniApps)
          ..where((t) => t.id.equals(manifest.id)))
        .getSingle();
  }

  /// Registers a manifest-only `web-shell` (v2) mini-app without downloading a ZIP.
  /// Enforces HTTPS-only `startUrl`, host allowlist, and no `NexoraBridge`.
  Future<InstalledMiniApp> installWebShellManifest(
    MiniAppManifest manifest, {
    String? sourceUrl,
  }) async {
    if (!manifest.isWebShell || manifest.startUrl == null) {
      throw const MiniAppInstallException(
        'Only validated web-shell manifests with HTTPS startUrl can be installed here.',
      );
    }
    final manifestJson = jsonEncode(manifest.toJson());
    final rootDir = await storageRootProvider();
    final shellDir = Directory(p.join(rootDir.path, 'miniapps', manifest.id));
    await shellDir.create(recursive: true);
    await File(p.join(shellDir.path, 'manifest.json'))
        .writeAsString(manifestJson, flush: true);

    final now = DateTime.now().toUtc();
    final existing = await (_db.select(_db.installedMiniApps)
          ..where((t) => t.id.equals(manifest.id)))
        .getSingleOrNull();
    await _db.into(_db.installedMiniApps).insertOnConflictUpdate(
          InstalledMiniAppsCompanion.insert(
            id: manifest.id,
            name: manifest.name,
            version: manifest.version,
            previousVersion: Value(existing?.version),
            developer: manifest.developer,
            description: manifest.description,
            type: MiniAppType.webapp.serializedName,
            entry: manifest.startUrl!,
            minimumHostVersion: manifest.minimumHostVersion,
            permissionsJson: Value(jsonEncode(manifest.permissions)),
            networkAllowed: const Value(true),
            offlineCapable: const Value(false),
            license: manifest.license,
            installPath: shellDir.path,
            sha256: _security.sha256Hex(utf8.encode(manifestJson)),
            sourceUrl: Value(sourceUrl ?? manifest.startUrl),
            manifestJson: Value(manifestJson),
            isEnabled: const Value(true),
            installedAt: existing?.installedAt ?? now,
            updatedAt: now,
          ),
        );
    await _logInstall(
      appId: manifest.id,
      action: existing == null ? 'install_webshell' : 'update_webshell',
      version: manifest.version,
      success: true,
      message: 'Installed web-shell ${manifest.name} v${manifest.version}',
    );
    return (_db.select(_db.installedMiniApps)
          ..where((t) => t.id.equals(manifest.id)))
        .getSingle();
  }

  /// Rolls back an updated mini-app to its preserved previous version snapshot.
  Future<InstalledMiniApp> rollback(String appId) async {
    final app = await (_db.select(_db.installedMiniApps)
          ..where((t) => t.id.equals(appId)))
        .getSingleOrNull();
    if (app == null || app.backupPath == null || app.previousVersion == null) {
      throw const MiniAppInstallException(
        'No previous version backup available for rollback.',
      );
    }

    final backupDir = Directory(app.backupPath!);
    if (!backupDir.existsSync()) {
      throw const MiniAppInstallException(
        'Backup snapshot directory no longer exists on disk.',
      );
    }

    final manifestFile = File(p.join(backupDir.path, 'manifest.json'));
    if (!manifestFile.existsSync()) {
      throw const MiniAppInstallException(
        'Backup snapshot is missing manifest.json.',
      );
    }
    final manifest =
        MiniAppManifest.parseJson(await manifestFile.readAsString());

    final currentDir = Directory(app.installPath);
    final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final restoredDir = Directory(
      p.join(p.dirname(app.installPath), 'v_${manifest.version}_$stamp'),
    );
    await backupDir.rename(restoredDir.path);
    if (currentDir.existsSync()) {
      await currentDir.delete(recursive: true);
    }

    await (_db.update(_db.installedMiniApps)..where((t) => t.id.equals(appId)))
        .write(
      InstalledMiniAppsCompanion(
        name: Value(manifest.name),
        version: Value(manifest.version),
        previousVersion: const Value(null),
        description: Value(manifest.description),
        type: Value(manifest.type.serializedName),
        entry: Value(manifest.entry),
        permissionsJson: Value(jsonEncode(manifest.permissions)),
        networkAllowed: Value(manifest.network),
        offlineCapable: Value(manifest.offline),
        installPath: Value(restoredDir.path),
        backupPath: const Value(null),
        manifestJson: Value(jsonEncode(manifest.toJson())),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );

    await _logInstall(
      appId: appId,
      action: 'rollback',
      version: manifest.version,
      success: true,
      message: 'Rolled back from v${app.version} to v${manifest.version}',
    );

    return (_db.select(_db.installedMiniApps)
          ..where((t) => t.id.equals(appId)))
        .getSingle();
  }

  /// Enables or disables an installed mini-app.
  Future<void> setEnabled(String appId, bool enabled) async {
    await (_db.update(_db.installedMiniApps)..where((t) => t.id.equals(appId)))
        .write(
      InstalledMiniAppsCompanion(
        isEnabled: Value(enabled),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  /// Uninstalls [appId], deleting extracted files, backup snapshot, isolated
  /// key-value storage, and permission records.
  Future<void> uninstall(String appId) async {
    final app = await (_db.select(_db.installedMiniApps)
          ..where((t) => t.id.equals(appId)))
        .getSingleOrNull();
    if (app == null) return;

    final dir = Directory(app.installPath);
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
    if (app.backupPath != null) {
      final bak = Directory(app.backupPath!);
      if (bak.existsSync()) {
        await bak.delete(recursive: true);
      }
    }
    final parentDir = Directory(p.dirname(app.installPath));
    if (parentDir.existsSync() &&
        p.basename(parentDir.path) == appId &&
        parentDir.listSync().isEmpty) {
      await parentDir.delete();
    }

    await _db.clearMiniAppData(appId);
    await (_db.delete(_db.installedMiniApps)..where((t) => t.id.equals(appId)))
        .go();
    await _logInstall(
      appId: appId,
      action: 'uninstall',
      version: app.version,
      success: true,
      message: 'Uninstalled ${app.name} v${app.version}',
    );
  }

  /// Computes total bytes consumed by all installed mini-app directories.
  Future<int> computeTotalStorageBytes() async {
    final rootDir = await storageRootProvider();
    final miniappsDir = Directory(p.join(rootDir.path, 'miniapps'));
    if (!miniappsDir.existsSync()) return 0;
    var total = 0;
    await for (final entity in miniappsDir.list(recursive: true)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  /// Reads recent installation & update logs.
  Future<List<MiniAppInstallLog>> getInstallLogs({String? appId}) {
    final query = _db.select(_db.miniAppInstallLogs)
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
      ]);
    if (appId != null) {
      query.where((t) => t.appId.equals(appId));
    }
    return (query..limit(50)).get();
  }

  /// Validates a `.nexora` archive in memory (Zip-Slip, sizes, manifest schema,
  /// declared assets, and signature status) without extracting or mutating state.
  Future<MiniAppPackageInspection> inspectPackageBytes(
    Uint8List packageBytes,
  ) async {
    final actualSha = _security.sha256Hex(packageBytes);
    final decoded = _decodeAndValidateArchive(packageBytes);
    final manifest = decoded.manifest;

    var signedAndTrusted = false;
    if (manifest.signature != null &&
        manifest.signature!.isNotEmpty &&
        trustedPublicKeysBase64.isNotEmpty) {
      final signedMessage =
          utf8.encode('${manifest.id}@${manifest.version}:$actualSha');
      for (final pubKey in trustedPublicKeysBase64) {
        if (await _security.verifyEd25519Signature(
          messageBytes: signedMessage,
          signatureBase64: manifest.signature!,
          publicKeyBase64: pubKey,
        )) {
          signedAndTrusted = true;
          break;
        }
      }
    }

    return MiniAppPackageInspection(
      manifest: manifest,
      sha256Hex: actualSha,
      packageBytesCount: packageBytes.length,
      totalUncompressedBytes: decoded.totalUncompressedBytes,
      isSignedAndTrusted: signedAndTrusted,
    );
  }

  ({
    MiniAppManifest manifest,
    List<(String, List<int>)> safeEntries,
    int totalUncompressedBytes,
  }) _decodeAndValidateArchive(Uint8List packageBytes) {
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(packageBytes);
    } catch (e) {
      throw MiniAppInstallException('Invalid .nexora ZIP archive: $e');
    }

    if (archive.files.length > maxArchiveEntries) {
      throw const MiniAppInstallException(
        'Archive exceeds maximum entry limit ($maxArchiveEntries).',
      );
    }

    ArchiveFile? manifestArchiveFile;
    final safeEntries = <(String normalizedPath, List<int> data)>[];
    var totalUncompressed = 0;

    for (final entry in archive.files) {
      if (entry.isSymbolicLink) {
        throw MiniAppInstallException(
          'Symbolic links are forbidden in .nexora packages (${entry.name}).',
        );
      }
      if (!entry.isFile) continue;

      final normalized = _normalizeAndValidateEntryPath(entry.name);
      final data = entry.content as List<int>;
      if (data.length > maxSingleFileBytes) {
        throw MiniAppInstallException(
          'Entry "$normalized" exceeds maximum single file size limit.',
        );
      }
      totalUncompressed += data.length;
      if (totalUncompressed > maxTotalExtractedBytes) {
        throw const MiniAppInstallException(
          'Extracted package size exceeds 30 MB safety limit.',
        );
      }
      if (normalized == 'manifest.json') {
        manifestArchiveFile = entry;
      }
      safeEntries.add((normalized, data));
    }

    if (manifestArchiveFile == null) {
      throw const MiniAppInstallException(
        'Package is missing required manifest.json at archive root.',
      );
    }

    final MiniAppManifest manifest;
    try {
      manifest = MiniAppManifest.parseJson(
        utf8.decode(manifestArchiveFile.content as List<int>),
      );
    } catch (e) {
      throw MiniAppInstallException('Manifest validation failed: $e');
    }

    if (manifest.type.isStaticLocal) {
      final normalizedEntry =
          _normalizeAndValidateEntryPath(manifest.entry);
      final hasEntry = safeEntries.any((e) => e.$1 == normalizedEntry);
      if (!hasEntry) {
        throw MiniAppInstallException(
          'Manifest entry "${manifest.entry}" not found inside package.',
        );
      }
    }
    final optionalAssets = <String>[
      ...manifest.injectCssFiles,
      ...manifest.injectJsFiles,
    ];
    for (final optionalAsset in optionalAssets) {
      if (optionalAsset.isNotEmpty) {
        final normalizedAsset = _normalizeAndValidateEntryPath(optionalAsset);
        final found = safeEntries.where((e) => e.$1 == normalizedAsset).toList();
        if (found.isEmpty) {
          throw MiniAppInstallException(
            'Manifest injected asset "$optionalAsset" not found inside package.',
          );
        }
        if (found.first.$2.length > MiniAppManifest.maxInjectAssetBytes) {
          throw MiniAppInstallException(
            'Injected asset "$optionalAsset" exceeds ${MiniAppManifest.maxInjectAssetBytes} bytes limit.',
          );
        }
      }
    }

    return (
      manifest: manifest,
      safeEntries: safeEntries,
      totalUncompressedBytes: totalUncompressed,
    );
  }

  /// Packs an unpacked mini-app directory into `.nexora` bytes for dev-mode import.
  Future<Uint8List> packDirectoryBytes(Directory sourceDir) async {
    if (!await sourceDir.exists()) {
      throw MiniAppInstallException(
        'Selected folder does not exist: ${sourceDir.path}',
      );
    }
    final manifestFile = File(p.join(sourceDir.path, 'manifest.json'));
    if (!await manifestFile.exists()) {
      throw const MiniAppInstallException(
        'Selected folder does not contain manifest.json',
      );
    }
    final archive = Archive();
    final files = sourceDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => !f.path.endsWith('.nexora'))
        .toList();
    for (final f in files) {
      final rel =
          p.relative(f.path, from: sourceDir.path).replaceAll('\\', '/');
      final bytes = await f.readAsBytes();
      archive.addFile(ArchiveFile(rel, bytes.length, bytes));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  /// Packages an unpacked folder (dev mode) and installs it through the
  /// standard manifest, size, and staging pipeline.
  Future<InstalledMiniApp> installFromDirectory({
    required Directory sourceDir,
  }) async {
    final zipBytes = await packDirectoryBytes(sourceDir);
    return installFromBytes(
      packageBytes: zipBytes,
      sourceUrl: 'dev-folder:${sourceDir.path}',
    );
  }

  Future<void> _logInstall({
    required String appId,
    required String action,
    required String version,
    required bool success,
    required String message,
  }) {
    return _db.into(_db.miniAppInstallLogs).insert(
      MiniAppInstallLogsCompanion.insert(
        appId: appId,
        action: action,
        version: version,
        success: success,
        message: message,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  String _normalizeAndValidateEntryPath(String rawName) {
    if (rawName.contains('\x00') || rawName.contains('\\')) {
      throw MiniAppInstallException('Illegal path character in "$rawName"');
    }
    if (rawName.startsWith('/') || rawName.contains(':')) {
      throw MiniAppInstallException('Absolute/drive path disallowed: "$rawName"');
    }
    final segments = rawName.split('/');
    if (segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
      throw MiniAppInstallException('Path traversal disallowed: "$rawName"');
    }
    return segments.join('/');
  }
}
