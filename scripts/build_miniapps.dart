import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// Packages example mini-apps (bundled offline seeds in `assets/miniapps/`) and
/// standalone repository packages under `nexora-miniapps/apps/` (such as `webapp`
/// packages NOT bundled inside the APK), computes SHA-256 digests and sizes, and
/// generates `nexora-miniapps/registry/apps.json`, `assets/registry/apps.json`,
/// and `nexora-miniapps/categories/*.json`.
Future<void> main(List<String> args) async {
  final root = Directory.current.path;
  final examplesDir = Directory(p.join(root, 'miniapp-sdk', 'examples'));
  final repoDir = Directory(p.join(root, 'nexora-miniapps'));
  final repoAppsDir = Directory(p.join(repoDir.path, 'apps'));
  final assetsMiniAppsDir = Directory(p.join(root, 'assets', 'miniapps'));
  final assetsRegistryDir = Directory(p.join(root, 'assets', 'registry'));

  await repoAppsDir.create(recursive: true);
  await Directory(p.join(repoDir.path, 'registry')).create(recursive: true);
  await Directory(p.join(repoDir.path, 'categories')).create(recursive: true);
  await assetsMiniAppsDir.create(recursive: true);
  await assetsRegistryDir.create(recursive: true);

  final categoriesByAppId = <String, String>{
    'com.nexora.example.focus': 'productivity',
    'com.nexora.example.scratchpad': 'utilities',
    'com.nexora.example.dicepass': 'utilities',
    'com.nexora.web.instagram': 'web-apps',
  };

  final featuredIds = <String>{
    'com.nexora.example.focus',
    'com.nexora.example.scratchpad',
    'com.nexora.web.instagram',
  };

  final registryApps = <Map<String, Object?>>[];
  final seenSlugs = <String>{};

  Future<void> packageAppDirectory({
    required Directory sourceDir,
    required bool bundleInApkAssets,
  }) async {
    final slug = p.basename(sourceDir.path);
    final manifestFile = File(p.join(sourceDir.path, 'manifest.json'));
    if (!manifestFile.existsSync()) return;
    if (!seenSlugs.add(slug)) return;

    final manifest =
        jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;
    final appId = manifest['id'] as String;
    final type = (manifest['type'] as String?) ?? 'web';
    final repoAppSlugDir = Directory(p.join(repoAppsDir.path, slug));
    await repoAppSlugDir.create(recursive: true);

    final archive = Archive();
    final files = sourceDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => !f.path.endsWith('.nexora'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    for (final file in files) {
      final rel = p.relative(file.path, from: sourceDir.path).replaceAll('\\', '/');
      final bytes = await file.readAsBytes();
      archive.addFile(ArchiveFile(rel, bytes.length, bytes));

      if (sourceDir.path != repoAppSlugDir.path) {
        final destMirror = File(p.join(repoAppSlugDir.path, rel));
        await destMirror.parent.create(recursive: true);
        await destMirror.writeAsBytes(bytes);
      }
    }

    final zipBytes = ZipEncoder().encode(archive);
    final sha = sha256.convert(zipBytes).toString();
    final packageFileName = '$slug.nexora';

    await File(p.join(repoAppSlugDir.path, packageFileName))
        .writeAsBytes(zipBytes);
    if (bundleInApkAssets && type != 'webapp') {
      await File(p.join(assetsMiniAppsDir.path, packageFileName))
          .writeAsBytes(zipBytes);
    }

    final injectCssRel = (manifest['injectCss'] as String?)?.trim();
    final cssVersion = (manifest['cssVersion'] as String?)?.trim();
    final category = categoriesByAppId[appId] ?? 'utilities';

    registryApps.add({
      'id': appId,
      'slug': slug,
      'name': manifest['name'],
      'developer': manifest['developer'],
      'description': manifest['description'],
      'category': category,
      'type': type,
      'version': manifest['version'],
      if (cssVersion != null && cssVersion.isNotEmpty) 'cssVersion': cssVersion,
      if (injectCssRel != null && injectCssRel.isNotEmpty)
        'cssUrl':
            'https://raw.githubusercontent.com/margacis2/nexora-miniapps/main/apps/$slug/$injectCssRel',
      'minimumHostVersion': manifest['minimumHostVersion'] ?? '0.1.0',
      'packageUrl':
          'https://raw.githubusercontent.com/margacis2/nexora-miniapps/main/apps/$slug/$packageFileName',
      if (bundleInApkAssets && type != 'webapp')
        'bundledAsset': 'assets/miniapps/$packageFileName',
      'sha256': sha,
      'packageSizeBytes': zipBytes.length,
      'permissions': manifest['permissions'] ?? const <String>[],
      'network': manifest['network'] ?? (type == 'webapp'),
      'offline': manifest['offline'] ?? (type != 'webapp'),
      'license': manifest['license'] ?? 'MIT',
      'sourceRepo':
          'https://github.com/margacis2/nexora-miniapps/tree/main/apps/$slug',
      'screenshots': const <String>[],
      'featured': featuredIds.contains(appId),
      'addedAt': '2026-12-09T00:00:00Z',
    });
  }

  // 1. Package offline seed examples (mirrored to repo AND bundled inside APK assets).
  if (examplesDir.existsSync()) {
    final dirs = examplesDir.listSync().whereType<Directory>().toList()
      ..sort((a, b) => p.basename(a.path).compareTo(p.basename(b.path)));
    for (final dir in dirs) {
      await packageAppDirectory(sourceDir: dir, bundleInApkAssets: true);
    }
  }

  // 2. Package standalone repository apps (e.g. "webapp" packages like Instagram),
  // kept ONLY in nexora-miniapps/apps/ and NEVER bundled into the NEXORA APK.
  if (repoAppsDir.existsSync()) {
    final dirs = repoAppsDir.listSync().whereType<Directory>().toList()
      ..sort((a, b) => p.basename(a.path).compareTo(p.basename(b.path)));
    for (final dir in dirs) {
      await packageAppDirectory(sourceDir: dir, bundleInApkAssets: false);
    }
  }

  // 3. Curated Type C external web integrations with honest compatibility notes.
  registryApps.addAll([
    {
      'id': 'com.nexora.web.wikipedia',
      'slug': 'wikipedia-reader',
      'name': 'Wikipedia Mobile Reader',
      'developer': 'NEXORA Web Catalogue',
      'description':
          'Lightweight encyclopedia web mini-app (requires connectivity; falls back cleanly to browser if offline).',
      'category': 'education',
      'type': 'external',
      'version': '1.0.0',
      'minimumHostVersion': '0.1.0',
      'packageUrl': 'https://en.m.wikipedia.org/',
      'sha256':
          '0000000000000000000000000000000000000000000000000000000000000000',
      'packageSizeBytes': 0,
      'permissions': const <String>['navigation'],
      'network': true,
      'offline': false,
      'license': 'CC-BY-SA-4.0',
      'sourceRepo': 'https://github.com/margacis2/nexora-miniapps',
      'screenshots': const <String>[],
      'featured': false,
      'addedAt': '2026-12-09T00:00:00Z',
    },
    {
      'id': 'com.nexora.web.whatsapp',
      'slug': 'whatsapp-bridge',
      'name': 'WhatsApp Web / App Bridge',
      'developer': 'NEXORA Integrations',
      'description':
          'Compatibility-tested WhatsApp integration. WhatsApp Web blocks standard mobile WebViews; opens official WhatsApp app or desktop-UA browser fallback.',
      'category': 'web-apps',
      'type': 'external',
      'version': '1.0.0',
      'minimumHostVersion': '0.1.0',
      'packageUrl': 'https://web.whatsapp.com/',
      'externalPackage': 'com.whatsapp',
      'sha256':
          '0000000000000000000000000000000000000000000000000000000000000000',
      'packageSizeBytes': 0,
      'permissions': const <String>['navigation'],
      'network': true,
      'offline': false,
      'license': 'Proprietary External Service',
      'sourceRepo': 'https://github.com/margacis2/nexora-miniapps',
      'screenshots': const <String>[],
      'featured': false,
      'addedAt': '2026-12-09T00:00:00Z',
    },
    {
      'id': 'com.nexora.web.openstreet',
      'slug': 'openstreetmap-web',
      'name': 'OpenStreetMap Web',
      'developer': 'NEXORA Web Catalogue',
      'description': 'Interactive OpenStreetMap web portal.',
      'category': 'shopping',
      'type': 'external',
      'version': '1.0.0',
      'minimumHostVersion': '0.1.0',
      'packageUrl': 'https://www.openstreetmap.org/',
      'sha256':
          '0000000000000000000000000000000000000000000000000000000000000000',
      'packageSizeBytes': 0,
      'permissions': const <String>['navigation'],
      'network': true,
      'offline': false,
      'license': 'ODbL-1.0',
      'sourceRepo': 'https://github.com/margacis2/nexora-miniapps',
      'screenshots': const <String>[],
      'featured': false,
      'addedAt': '2026-12-09T00:00:00Z',
    },
  ]);

  final masterRegistry = {
    'registryVersion': 1,
    'repository': 'https://github.com/margacis2/nexora-miniapps',
    'generatedAt': '2026-12-09T00:00:00Z',
    'apps': registryApps,
  };
  final encodedRegistry =
      const JsonEncoder.withIndent('  ').convert(masterRegistry);

  await File(p.join(repoDir.path, 'registry', 'apps.json'))
      .writeAsString(encodedRegistry);
  await File(p.join(assetsRegistryDir.path, 'apps.json'))
      .writeAsString(encodedRegistry);

  const allCategories = [
    'productivity',
    'utilities',
    'entertainment',
    'education',
    'shopping',
    'development',
    'web-apps',
  ];
  for (final cat in allCategories) {
    final matching =
        registryApps.where((e) => e['category'] == cat).toList(growable: false);
    final catJson = const JsonEncoder.withIndent('  ').convert({
      'category': cat,
      'apps': matching,
    });
    await File(p.join(repoDir.path, 'categories', '$cat.json'))
        .writeAsString(catJson);
  }

  stdout.writeln(
    'Packaged ${registryApps.length} registry entries cleanly.',
  );
}
