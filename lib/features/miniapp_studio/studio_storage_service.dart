import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/miniapp_installer/miniapp_installer_service.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import 'studio_project.dart';

class BuiltNexoraPackage {
  const BuiltNexoraPackage({
    required this.filePath,
    required this.sha256Hex,
    required this.sizeBytes,
    required this.manifest,
  });

  final String filePath;
  final String sha256Hex;
  final int sizeBytes;
  final MiniAppManifest manifest;
}

/// Persists offline Mini-App Studio projects and compiles `.nexora` packages.
class StudioStorageService {
  const StudioStorageService({
    this.rootProvider,
  });

  final Future<Directory> Function()? rootProvider;

  Future<Directory> _studioRoot() async {
    final base = rootProvider != null
        ? await rootProvider!()
        : await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'miniapp_studio'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<StudioProject>> listProjects() async {
    final root = await _studioRoot();
    final projects = <StudioProject>[];
    await for (final entity in root.list()) {
      if (entity is! Directory) continue;
      final metaFile = File(p.join(entity.path, 'studio_project.json'));
      if (!await metaFile.exists()) continue;
      try {
        final decoded =
            jsonDecode(await metaFile.readAsString()) as Map<String, dynamic>;
        projects.add(StudioProject.fromJson(decoded));
      } catch (_) {}
    }
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  Future<void> saveProject(StudioProject project) async {
    final root = await _studioRoot();
    final safeDirName = project.id.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final projDir = Directory(p.join(root.path, safeDirName));
    if (!await projDir.exists()) {
      await projDir.create(recursive: true);
    }
    final filesToSave = project.mode == StudioMode.beginner
        ? project.generateFromVisualDesign()
        : project.files;

    final updated = project.copyWith(
      files: filesToSave,
      updatedAt: DateTime.now().toUtc(),
    );
    await File(p.join(projDir.path, 'studio_project.json'))
        .writeAsString(const JsonEncoder.withIndent('  ').convert(updated.toJson()));

    for (final entry in filesToSave.entries) {
      final rel = p.normalize(entry.key);
      if (p.isAbsolute(rel) || rel.startsWith('..')) continue;
      final outFile = File(p.join(projDir.path, 'src', rel));
      await outFile.parent.create(recursive: true);
      await outFile.writeAsString(entry.value);
    }
  }

  Future<void> deleteProject(String projectId) async {
    final root = await _studioRoot();
    final safeDirName = projectId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final projDir = Directory(p.join(root.path, safeDirName));
    if (await projDir.exists()) {
      await projDir.delete(recursive: true);
    }
  }

  /// Validates `manifest.json` and builds a `.nexora` ZIP package with SHA-256.
  Future<BuiltNexoraPackage> buildNexoraPackage(StudioProject project) async {
    final files = project.mode == StudioMode.beginner
        ? project.generateFromVisualDesign()
        : project.files;
    final manifestRaw = files['manifest.json'];
    if (manifestRaw == null || manifestRaw.trim().isEmpty) {
      throw const FormatException('manifest.json is missing from project');
    }
    final manifest = MiniAppManifest.parseJson(manifestRaw);

    final archive = Archive();
    for (final entry in files.entries) {
      final bytes = utf8.encode(entry.value);
      archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
    }
    final zipBytes = ZipEncoder().encode(archive);
    final sha256Hex = sha256.convert(zipBytes).toString();

    final root = await _studioRoot();
    final buildsDir = Directory(p.join(root.path, '_builds'));
    if (!await buildsDir.exists()) {
      await buildsDir.create(recursive: true);
    }
    final safeFile =
        '${manifest.id.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}_${manifest.version}.nexora';
    final outFile = File(p.join(buildsDir.path, safeFile));
    await outFile.writeAsBytes(zipBytes, flush: true);

    return BuiltNexoraPackage(
      filePath: outFile.path,
      sha256Hex: sha256Hex,
      sizeBytes: zipBytes.length,
      manifest: manifest,
    );
  }

  /// Builds the `.nexora` package and installs it directly into NEXORA runtime.
  Future<BuiltNexoraPackage> buildAndInstall({
    required StudioProject project,
    required MiniAppInstallerService installer,
  }) async {
    await saveProject(project);
    final pkg = await buildNexoraPackage(project);
    final bytes = await File(pkg.filePath).readAsBytes();
    await installer.installFromBytes(
      packageBytes: bytes,
      expectedSha256: pkg.sha256Hex,
      sourceUrl: 'studio://local/${pkg.manifest.id}',
    );
    return pkg;
  }
}
