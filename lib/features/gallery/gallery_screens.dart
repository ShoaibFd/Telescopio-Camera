// lib/features/gallery/screens/gallery_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../../../ads/ads_service.dart';
import '../../../ads/banner_ad.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_router.dart';
import '../../../shared/widgets/app_widgets.dart';

// ─── Gallery Provider ─────────────────────────────────────────────────────────
enum MediaFilter { all, photos }

class GalleryState {
  final List<MediaItem> items;
  final bool isLoading;
  final MediaFilter filter;
  final Set<String> selectedPaths;
  final bool isSelecting;

  const GalleryState({
    this.items = const [],
    this.isLoading = false,
    this.filter = MediaFilter.all,
    this.selectedPaths = const {},
    this.isSelecting = false,
  });

  List<MediaItem> get filteredItems {
    if (filter == MediaFilter.photos) {
      return items.where((m) => !m.isVideo).toList();
    }
    return items;
  }

  GalleryState copyWith({
    List<MediaItem>? items,
    bool? isLoading,
    MediaFilter? filter,
    Set<String>? selectedPaths,
    bool? isSelecting,
  }) {
    return GalleryState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      filter: filter ?? this.filter,
      selectedPaths: selectedPaths ?? this.selectedPaths,
      isSelecting: isSelecting ?? this.isSelecting,
    );
  }
}

class MediaItem {
  final String path;
  final bool isVideo;
  final DateTime createdAt;
  final int sizeBytes;

  const MediaItem({
    required this.path,
    required this.isVideo,
    required this.createdAt,
    required this.sizeBytes,
  });

  String get fileName => path.split('/').last;
  String get sizeFormatted {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024)
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class GalleryNotifier extends StateNotifier<GalleryState> {
  GalleryNotifier() : super(const GalleryState());

  Future<void> loadMedia() async {
    state = state.copyWith(isLoading: true);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final TelescopioDir = Directory('${dir.path}/TelescopioCamera');

      if (!await TelescopioDir.exists()) {
        state = state.copyWith(isLoading: false, items: []);
        return;
      }

      final entities = await TelescopioDir.list().toList();
      final items = <MediaItem>[];

      for (final entity in entities) {
        if (entity is File) {
          final path = entity.path;
          final lower = path.toLowerCase();
          if (lower.endsWith('.jpg') ||
              lower.endsWith('.jpeg') ||
              lower.endsWith('.mp4')) {
            final stat = await entity.stat();
            items.add(
              MediaItem(
                path: path,
                isVideo: lower.endsWith('.mp4'),
                createdAt: stat.modified,
                sizeBytes: stat.size,
              ),
            );
          }
        }
      }

      // Sort newest first
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = state.copyWith(isLoading: false, items: items);
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  void setFilter(MediaFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void toggleSelect(String path) {
    final selected = Set<String>.from(state.selectedPaths);
    if (selected.contains(path)) {
      selected.remove(path);
    } else {
      selected.add(path);
    }
    state = state.copyWith(
      selectedPaths: selected,
      isSelecting: selected.isNotEmpty,
    );
  }

  void clearSelection() {
    state = state.copyWith(selectedPaths: {}, isSelecting: false);
  }

  Future<void> deleteSelected() async {
    final toDelete = state.selectedPaths;
    for (final path in toDelete) {
      try {
        await File(path).delete();
      } catch (_) {}
    }
    final remaining =
        state.items.where((m) => !toDelete.contains(m.path)).toList();
    state = state.copyWith(
      items: remaining,
      selectedPaths: {},
      isSelecting: false,
    );
  }
}

final galleryProvider = StateNotifierProvider<GalleryNotifier, GalleryState>((
  ref,
) {
  return GalleryNotifier();
});

// ─── Gallery Screen ───────────────────────────────────────────────────────────
class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(galleryProvider.notifier).loadMedia());
  }

  /// Opens the full screen viewer, showing an interstitial first when the
  /// cooldown allows it. The navigator is captured before the await so the
  /// route still pushes if this screen is disposed behind the ad.
  void _openPreview(MediaItem item) {
    final nav = Navigator.of(context);
    AdsService.instance.showInterstitialThen(
      () => nav.pushNamed(
        AppRouter.preview,
        arguments: {'path': item.path, 'isVideo': item.isVideo},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gallery = ref.watch(galleryProvider);

    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      appBar: _buildAppBar(gallery),
      body: gallery.isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 2,
              ),
            )
          : Column(
              children: [
                // Filter bar
                _FilterBar(
                  current: gallery.filter,
                  onChanged: (f) =>
                      ref.read(galleryProvider.notifier).setFilter(f),
                  counts: {
                    MediaFilter.all: gallery.items.length,
                    MediaFilter.photos:
                        gallery.items.where((m) => !m.isVideo).length,
                  },
                ),

                // Grid
                Expanded(
                  child: gallery.filteredItems.isEmpty
                      ? _EmptyGallery(filter: gallery.filter)
                      : _MediaGrid(
                          items: gallery.filteredItems,
                          selectedPaths: gallery.selectedPaths,
                          isSelecting: gallery.isSelecting,
                          onTap: (item) {
                            if (gallery.isSelecting) {
                              ref
                                  .read(galleryProvider.notifier)
                                  .toggleSelect(item.path);
                            } else {
                              _openPreview(item);
                            }
                          },
                          onLongPress: (item) {
                            ref
                                .read(galleryProvider.notifier)
                                .toggleSelect(item.path);
                          },
                        ),
                ),
              ],
            ),
      // The selection bar and the banner share this slot. BottomBannerAd adds
      // the system navigation inset itself, so nothing lands under the nav bar.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (gallery.isSelecting)
            _SelectionBar(
              count: gallery.selectedPaths.length,
              onDelete: () async {
                final confirm = await _confirmDelete(context);
                if (confirm == true) {
                  ref.read(galleryProvider.notifier).deleteSelected();
                }
              },
              onCancel: () =>
                  ref.read(galleryProvider.notifier).clearSelection(),
            ),
          const BottomBannerAd(),
        ],
      ),
    );
  }

  AppBar _buildAppBar(GalleryState gallery) {
    return AppBar(
      backgroundColor: AppColors.bgSecondary,
      leading: IconButton(
        icon: gallery.isSelecting
            ? const Icon(Icons.close)
            : const Icon(Icons.arrow_back_ios_new_rounded),
        onPressed: () {
          if (gallery.isSelecting) {
            ref.read(galleryProvider.notifier).clearSelection();
          } else {
            Navigator.of(context).pop();
          }
        },
        color: AppColors.textPrimary,
      ),
      title: Text(
        gallery.isSelecting
            ? '${gallery.selectedPaths.length} Selected'
            : 'Gallery',
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        if (!gallery.isSelecting)
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.textSecondary,
            ),
            onPressed: () => ref.read(galleryProvider.notifier).loadMedia(),
          ),
        const SizedBox(width: 8),
      ],
      elevation: 0,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: AppColors.border),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Media',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: const Text(
          'This will permanently delete the selected items. This cannot be undone.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final MediaFilter current;
  final ValueChanged<MediaFilter> onChanged;
  final Map<MediaFilter, int> counts;

  const _FilterBar({
    required this.current,
    required this.onChanged,
    required this.counts,
  });

  @override
  Widget build(BuildContext context) {
    const filters = [
      (MediaFilter.all, 'All'),
      (MediaFilter.photos, 'Photos'),
    ];

    return Container(
      color: AppColors.bgSecondary,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: filters.map((f) {
          final isActive = f.$1 == current;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () => onChanged(f.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.accent : AppColors.bgElevated,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  children: [
                    Text(
                      f.$2,
                      style: TextStyle(
                        color: isActive
                            ? AppColors.textOnAccent
                            : AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? Colors.black.withOpacity(0.2)
                            : AppColors.bgPrimary,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${counts[f.$1] ?? 0}',
                        style: TextStyle(
                          color: isActive
                              ? AppColors.textOnAccent
                              : AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MediaGrid extends StatelessWidget {
  final List<MediaItem> items;
  final Set<String> selectedPaths;
  final bool isSelecting;
  final ValueChanged<MediaItem> onTap;
  final ValueChanged<MediaItem> onLongPress;

  const _MediaGrid({
    required this.items,
    required this.selectedPaths,
    required this.isSelecting,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = selectedPaths.contains(item.path);

        return GestureDetector(
          onTap: () => onTap(item),
          onLongPress: () => onLongPress(item),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Thumbnail
              item.isVideo
                  ? Container(
                      color: AppColors.bgElevated,
                      child: const Icon(
                        Icons.play_circle_fill_rounded,
                        color: AppColors.textMuted,
                        size: 36,
                      ),
                    )
                  : Image.file(File(item.path), fit: BoxFit.cover),

              // Video badge
              if (item.isVideo)
                Positioned(
                  bottom: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Icon(
                      Icons.videocam_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),

              // Selection overlay
              if (isSelecting)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  color: isSelected
                      ? AppColors.accent.withOpacity(0.35)
                      : Colors.transparent,
                  child: isSelected
                      ? const Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.accent,
                              size: 22,
                            ),
                          ),
                        )
                      : const Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(
                              Icons.radio_button_unchecked,
                              color: Colors.white60,
                              size: 20,
                            ),
                          ),
                        ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyGallery extends StatelessWidget {
  final MediaFilter filter;
  const _EmptyGallery({required this.filter});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.bgElevated,
            ),
            child: const Icon(
              Icons.photo_library_outlined,
              color: AppColors.textMuted,
              size: 36,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No media yet',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Capture your first photo or video\nwith Telescopio Camera',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  final int count;
  final VoidCallback onDelete;
  final VoidCallback onCancel;

  const _SelectionBar({
    required this.count,
    required this.onDelete,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bgSecondary,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Row(
        children: [
          Expanded(
            child: OutlineButton(label: 'Cancel', onTap: onCancel),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AccentButton(
              label: 'Delete ($count)',
              onTap: onDelete,
              icon: Icons.delete_rounded,
            ),
          ),
        ],
      ),
    );
  }
}
