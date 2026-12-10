import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/design/design_system.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'file_manager_models.dart';

/// ES File Explorer-style dual home showing storage rings/bars, live MediaStore
/// categories, quick-access shortcuts, Favorites, Recycle Bin, Clean analyzer,
/// and the documented remote-storage plugin extension entry.
class FileManagerHomeView extends StatelessWidget {
  const FileManagerHomeView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onRequestStorageAccess,
    required this.onAddSafFolder,
    required this.onOpenPath,
    required this.onOpenSafVolume,
    required this.onOpenCategory,
    required this.onOpenCleanAnalyzer,
    required this.onOpenTrash,
    required this.onOpenRemoteStubInfo,
    required this.onRemoveFavorite,
  });

  final FileManagerState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onRequestStorageAccess;
  final VoidCallback onAddSafFolder;
  final void Function(String path, String title) onOpenPath;
  final void Function(StorageVolumeInfo vol) onOpenSafVolume;
  final void Function(String categoryKey, String title) onOpenCategory;
  final VoidCallback onOpenCleanAnalyzer;
  final VoidCallback onOpenTrash;
  final VoidCallback onOpenRemoteStubInfo;
  final ValueChanged<String> onRemoveFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mod = ModuleTheme.of(context).paletteFor('file_manager');
    final snap = state.homeSnapshot;
    final access = state.storageAccess;
    final hasAccess = access?.hasBroadOrSafAccess ?? false;

    final primaryVol = (snap != null && snap.volumes.isNotEmpty)
        ? snap.volumes.first
        : StorageVolumeInfo(
            id: 'primary',
            label: 'Internal Storage',
            rootPath: snap?.internalRoot ?? '',
            totalBytes: 0,
            freeBytes: 0,
            usedBytes: 0,
            isRemovable: false,
            isWritable: true,
          );

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ResponsivePageContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 92),
          children: [
            if (access != null && !hasAccess)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NexoraCard(
                  accentColor: mod.accent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.folder_off_outlined, color: mod.accent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              access.isPlayFlavor
                                  ? 'Folder Access Required'
                                  : 'Grant All-Files Access',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        access.isPlayFlavor
                            ? 'Play builds use Android Storage Access Framework folder grants & MediaStore.'
                            : 'Allow All-Files Access to browse folders, archives, APKs, and duplicates cleanly.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: onRequestStorageAccess,
                            icon: const Icon(Icons.lock_open_rounded, size: 18),
                            label: Text(
                              access.isPlayFlavor ? 'Grant Folder' : 'Allow Access',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: onAddSafFolder,
                            icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                            label: const Text('Pick SAF Tree'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            // Storage ring + volume cards
            NexoraCard(
              accentColor: mod.accent,
              onTap: primaryVol.rootPath.isNotEmpty
                  ? () => onOpenPath(primaryVol.rootPath, primaryVol.label)
                  : null,
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: CustomPaint(
                      painter: _StorageRingPainter(
                        ratio: primaryVol.totalBytes > 0
                            ? (primaryVol.usedBytes / primaryVol.totalBytes)
                                .clamp(0.0, 1.0)
                            : 0.0,
                        trackColor: theme.colorScheme.surfaceContainerHighest,
                        progressColor: mod.accent,
                      ),
                      child: Center(
                        child: Text(
                          primaryVol.totalBytes > 0
                              ? '${((primaryVol.usedBytes / primaryVol.totalBytes) * 100).round()}%'
                              : '--',
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          primaryVol.label,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          primaryVol.totalBytes > 0
                              ? '${formatFileBytes(primaryVol.usedBytes)} used / ${formatFileBytes(primaryVol.totalBytes)}'
                              : 'Tap to inspect local files',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          primaryVol.totalBytes > 0
                              ? '${formatFileBytes(primaryVol.freeBytes)} free'
                              : 'Background Kotlin FileService ready',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: mod.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),

            if (snap != null && snap.volumes.length > 1) ...[
              const SizedBox(height: 10),
              ...snap.volumes.skip(1).map(
                    (vol) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: NexoraCard(
                        onTap: () => onOpenSafVolume(vol),
                        child: Row(
                          children: [
                            Icon(
                              vol.isRemovable
                                  ? Icons.sd_storage_outlined
                                  : Icons.storage_outlined,
                              color: mod.accent,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(vol.label, style: theme.textTheme.titleSmall),
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value: vol.totalBytes > 0
                                        ? (vol.usedBytes / vol.totalBytes).clamp(0.0, 1.0)
                                        : 0,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${formatFileBytes(vol.freeBytes)} free of ${formatFileBytes(vol.totalBytes)}',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],

            const SizedBox(height: 16),
            const NexoraSectionHeader(title: 'Categories'),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 600 ? 4 : 3;
                final categories = [
                  (key: 'images', title: 'Images', icon: Icons.image_outlined, color: const Color(0xFFEC4899)),
                  (key: 'videos', title: 'Videos', icon: Icons.videocam_outlined, color: const Color(0xFF8B5CF6)),
                  (key: 'audio', title: 'Audio', icon: Icons.audiotrack_outlined, color: const Color(0xFF06B6D4)),
                  (key: 'documents', title: 'Docs', icon: Icons.description_outlined, color: const Color(0xFFF59E0B)),
                  (key: 'downloads', title: 'Downloads', icon: Icons.download_outlined, color: const Color(0xFF10B981)),
                  (key: 'apks', title: 'APKs', icon: Icons.android_outlined, color: const Color(0xFF84CC16)),
                  (key: 'archives', title: 'Archives', icon: Icons.folder_zip_outlined, color: const Color(0xFFEF4444)),
                  (key: 'recent', title: 'Recent', icon: Icons.history_rounded, color: const Color(0xFF3B82F6)),
                  (key: 'large', title: 'Large Files', icon: Icons.data_usage_rounded, color: const Color(0xFFF97316)),
                ];
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categories.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: constraints.maxWidth < 360 ? 0.92 : 1.08,
                  ),
                  itemBuilder: (context, i) {
                    final cat = categories[i];
                    final count = snap?.categoryCounts[cat.key] ?? 0;
                    final bytes = snap?.categorySizes[cat.key] ?? 0;
                    return NexoraCard(
                      padding: const EdgeInsets.all(8),
                      onTap: () => onOpenCategory(cat.key, cat.title),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(cat.icon, color: cat.color, size: 22),
                          const SizedBox(height: 5),
                          Text(
                            cat.title,
                            style: theme.textTheme.labelMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$count • ${formatFileBytes(bytes)}',
                            style: theme.textTheme.labelSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 16),
            const NexoraSectionHeader(title: 'Quick Access'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (snap != null && snap.internalRoot.isNotEmpty)
                  NexoraChip(
                    label: 'Internal',
                    icon: Icons.phone_android_rounded,
                    onSelected: () => onOpenPath(snap.internalRoot, 'Internal'),
                  ),
                if (snap?.downloadsDir != null && snap!.downloadsDir!.isNotEmpty)
                  NexoraChip(
                    label: 'Downloads',
                    icon: Icons.download_rounded,
                    onSelected: () => onOpenPath(snap.downloadsDir!, 'Downloads'),
                  ),
                if (snap?.dcimDir != null && snap!.dcimDir!.isNotEmpty)
                  NexoraChip(
                    label: 'DCIM',
                    icon: Icons.camera_alt_outlined,
                    onSelected: () => onOpenPath(snap.dcimDir!, 'DCIM'),
                  ),
                if (snap?.picturesDir != null && snap!.picturesDir!.isNotEmpty)
                  NexoraChip(
                    label: 'Pictures',
                    icon: Icons.photo_library_outlined,
                    onSelected: () => onOpenPath(snap.picturesDir!, 'Pictures'),
                  ),
                if (snap?.documentsDir != null && snap!.documentsDir!.isNotEmpty)
                  NexoraChip(
                    label: 'Documents',
                    icon: Icons.article_outlined,
                    onSelected: () => onOpenPath(snap.documentsDir!, 'Documents'),
                  ),
                if (snap?.whatsappMediaDir != null && snap!.whatsappMediaDir!.isNotEmpty)
                  NexoraChip(
                    label: 'WhatsApp',
                    icon: Icons.chat_bubble_outline_rounded,
                    onSelected: () => onOpenPath(snap.whatsappMediaDir!, 'WhatsApp Media'),
                  ),
                if (snap?.telegramMediaDir != null && snap!.telegramMediaDir!.isNotEmpty)
                  NexoraChip(
                    label: 'Telegram',
                    icon: Icons.send_outlined,
                    onSelected: () => onOpenPath(snap.telegramMediaDir!, 'Telegram'),
                  ),
                NexoraChip(
                  label: 'SD / USB SAF',
                  icon: Icons.usb_rounded,
                  onSelected: onAddSafFolder,
                ),
              ],
            ),

            if (state.favorites.isNotEmpty) ...[
              const SizedBox(height: 16),
              const NexoraSectionHeader(title: 'Favorites'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: state.favorites
                    .map(
                      (fav) => InputChip(
                        avatar: Icon(Icons.star_rounded, color: mod.accent, size: 16),
                        label: Text(
                          fav.split(RegExp(r'[/\\]')).where((e) => e.isNotEmpty).lastOrNull ?? fav,
                        ),
                        onPressed: () => onOpenPath(fav, 'Favorite'),
                        onDeleted: () => onRemoveFavorite(fav),
                      ),
                    )
                    .toList(),
              ),
            ],

            const SizedBox(height: 16),
            const NexoraSectionHeader(title: 'Storage Utilities'),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, c) {
                final cleanCard = NexoraCard(
                  accentColor: mod.accent,
                  onTap: onOpenCleanAnalyzer,
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: mod.accent.withValues(alpha: 0.14),
                        child: Icon(Icons.cleaning_services_outlined, color: mod.accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Clean & Analyze', style: theme.textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              'Find duplicates, largest files & junk',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                );
                final trashCard = NexoraCard(
                  onTap: onOpenTrash,
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.errorContainer,
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Recycle Bin', style: theme.textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              '${state.trashItems.length} item(s) • 30-day retention',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                );
                if (c.maxWidth >= 600) {
                  return Row(
                    children: [
                      Expanded(child: cleanCard),
                      const SizedBox(width: 10),
                      Expanded(child: trashCard),
                    ],
                  );
                }
                return Column(
                  children: [
                    cleanCard,
                    const SizedBox(height: 8),
                    trashCard,
                  ],
                );
              },
            ),

            const SizedBox(height: 10),
            NexoraCard(
              onTap: onOpenRemoteStubInfo,
              child: Row(
                children: [
                  const Icon(Icons.cloud_queue_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Network & Remote Storage', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          'FTP, SFTP, SMB & WebDAV extension hook (installable add-on out of core scope)',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.info_outline_rounded, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageRingPainter extends CustomPainter {
  const _StorageRingPainter({
    required this.ratio,
    required this.trackColor,
    required this.progressColor,
  });

  final double ratio;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 7.0;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final progPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    if (ratio > 0) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * ratio, false, progPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StorageRingPainter old) =>
      old.ratio != ratio ||
      old.trackColor != trackColor ||
      old.progressColor != progressColor;
}
