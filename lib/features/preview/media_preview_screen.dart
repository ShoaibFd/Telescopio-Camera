// lib/features/preview/screens/media_preview_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:video_player/video_player.dart'
    show VideoPlayerController, VideoPlayer, VideoProgressIndicator, VideoProgressColors;

import '../../../ads/ad_helpers.dart';
import '../../../ads/ads_service.dart';
import '../../../ads/banner_ad.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../gallery/gallery_screens.dart';

class MediaPreviewScreen extends ConsumerStatefulWidget {
  final String mediaPath;
  final bool isVideo;

  const MediaPreviewScreen({
    super.key,
    required this.mediaPath,
    required this.isVideo,
  });

  @override
  ConsumerState<MediaPreviewScreen> createState() => _MediaPreviewScreenState();
}

class _MediaPreviewScreenState extends ConsumerState<MediaPreviewScreen> {
  VideoPlayerController? _videoController;
  bool _isPlaying = false;
  bool _showControls = true;

  // For image pan/zoom
  final TransformationController _transformationController =
      TransformationController();
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    // edge-to-edge, NOT immersiveSticky: this screen shows a banner at the
    // bottom, and hiding the navigation bar would zero the inset that lifts
    // it - the buttons then reappear on top of the ad. The bars also stay
    // available for the top/bottom gradient bars to inset against.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (widget.isVideo) _initVideo();
  }

  Future<void> _initVideo() async {
    _videoController = VideoPlayerController.file(File(widget.mediaPath));
    await _videoController!.initialize();
    setState(() {});
    _videoController!.addListener(_onVideoUpdate);
  }

  void _onVideoUpdate() {
    if (mounted) setState(() => _isPlaying = _videoController!.value.isPlaying);
  }

  void _togglePlayback() {
    if (_videoController == null) return;
    if (_isPlaying) {
      _videoController!.pause();
    } else {
      _videoController!.play();
    }
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
  }

  /// Exporting a file out of the app is this screen's premium action, so it
  /// carries an opt-in rewarded ad. The save still runs when the user skips -
  /// the ad is a bonus, never a toll gate on their own file.
  Future<void> _downloadToGallery() async {
    if (!mounted) return;
    await showRewardedWithConsent(
      context,
      title: 'Support Telescopio Camera',
      message:
          'Watch a short video to save this '
          '${widget.isVideo ? 'video' : 'photo'} to your gallery and support '
          'further updates.',
      watchLabel: 'Watch & save',
      skipLabel: 'Save anyway',
    );
    if (!mounted) return;

    final name = widget.mediaPath.split('/').last;
    final result = await SaverGallery.saveFile(
      filePath: widget.mediaPath,
      fileName: name,
      androidRelativePath: 'Pictures/TelescopioCamera',
      skipIfExists: false,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.isSuccess ? 'Saved to gallery' : 'Save failed'),
          backgroundColor:
              result.isSuccess ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  Future<void> _deleteMedia() async {
    final confirm = await showDialog<bool>(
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
        content: Text(
          'Delete this ${widget.isVideo ? 'video' : 'photo'}? This cannot be undone.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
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
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await File(widget.mediaPath).delete();
        ref.read(galleryProvider.notifier).loadMedia();
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete file'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  /// Interstitial first, then the options sheet. The navigator is captured
  /// before the await so the sheet still opens if this screen was disposed
  /// while the ad was on screen.
  void _showEditOptions() {
    final nav = Navigator.of(context);
    AdsService.instance.showInterstitialThen(() {
      if (!nav.mounted) return;
      showModalBottomSheet(
        context: nav.context,
        backgroundColor: AppColors.bgCard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        // Sheets run to the very bottom edge of the screen, so the content
        // claims the navigation inset itself to stay clear of the nav buttons.
        builder: (_) => SafeArea(top: false, child: _EditOptionsSheet()),
      );
    });
  }

  @override
  void dispose() {
    _videoController?.removeListener(_onVideoUpdate);
    _videoController?.dispose();
    _transformationController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        child: Stack(
          children: [
            // Media content
            Center(
              child: widget.isVideo ? _buildVideoPlayer() : _buildImageViewer(),
            ),

            // Top bar
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: _buildTopBar(),
            ),

            // Bottom bar
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: _buildBottomBar(),
              ),
            ),

            // Video play button overlay
            if (widget.isVideo && !_isPlaying && _showControls)
              Center(
                child: GestureDetector(
                  onTap: _togglePlayback,
                  child: GlassContainer(
                    padding: const EdgeInsets.all(20),
                    borderRadius: BorderRadius.circular(50),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageViewer() {
    return InteractiveViewer(
      transformationController: _transformationController,
      minScale: 0.8,
      maxScale: 5.0,
      onInteractionEnd: (details) {
        setState(() {
          _isZoomed =
              _transformationController.value.getMaxScaleOnAxis() > 1.05;
        });
      },
      child: Image.file(
        File(widget.mediaPath),
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(
            Icons.broken_image_rounded,
            color: AppColors.textMuted,
            size: 64,
          ),
        ),
      ),
    );
  }

  Widget _buildVideoPlayer() {
    if (_videoController == null || !_videoController!.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.accent,
          strokeWidth: 2,
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        _toggleControls();
        _togglePlayback();
      },
      child: AspectRatio(
        aspectRatio: _videoController!.value.aspectRatio,
        child: VideoPlayer(_videoController!),
      ),
    );
  }

  Widget _buildTopBar() {
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black87, Colors.transparent],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(
              child: Text(
                File(widget.mediaPath).path.split('/').last,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
              onPressed: _showFileInfo,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black87, Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.only(bottom: 0),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Video progress bar
            if (widget.isVideo && _videoController?.value.isInitialized == true)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: VideoProgressIndicator(
                  _videoController!,
                  allowScrubbing: true,
                  colors: const VideoProgressColors(
                    playedColor: AppColors.accent,
                    bufferedColor: Colors.white30,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),

            const SizedBox(height: 8),

            // Action buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ActionButton(
                    icon: Icons.download_rounded,
                    label: 'Download',
                    onTap: _downloadToGallery,
                  ),
                  if (!widget.isVideo)
                    _ActionButton(
                      icon: Icons.tune_rounded,
                      label: 'Edit',
                      onTap: _showEditOptions,
                    ),
                  if (_isZoomed)
                    _ActionButton(
                      icon: Icons.zoom_out_rounded,
                      label: 'Reset',
                      onTap: () {
                        _transformationController.value = Matrix4.identity();
                        setState(() => _isZoomed = false);
                      },
                    ),
                  _ActionButton(
                    icon: Icons.delete_rounded,
                    label: 'Delete',
                    color: AppColors.error,
                    onTap: _deleteMedia,
                  ),
                ],
              ),
            ),

            // Banner below the action row. The enclosing SafeArea has already
            // cleared the system navigation bar, so the ad can never cover the
            // delete/download buttons or the nav buttons themselves.
            const BottomBannerAd(backgroundColor: Colors.black87),
          ],
        ),
      ),
    );
  }

  void _showFileInfo() async {
    final file = File(widget.mediaPath);
    final stat = await file.stat();
    final sizeKB = (stat.size / 1024).toStringAsFixed(1);
    final sizeMB = (stat.size / (1024 * 1024)).toStringAsFixed(2);

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      // Sheets deliberately run to the very bottom edge of the screen, so the
      // content claims the navigation inset itself - otherwise the last row of
      // the file info ends up under the nav buttons.
      builder: (_) => SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'File Info',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            _InfoRow('Name', file.path.split('/').last),
            _InfoRow('Type', widget.isVideo ? 'Video (MP4)' : 'Photo (JPEG)'),
            _InfoRow('Size', '$sizeMB MB ($sizeKB KB)'),
            _InfoRow('Created', _formatDate(stat.modified)),
            _InfoRow('Path', file.parent.path),
            const SizedBox(height: 8),
          ],
        ),
      )),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassContainer(
            padding: const EdgeInsets.all(14),
            borderRadius: BorderRadius.circular(18),
            tintColor: (color ?? Colors.white).withOpacity(0.1),
            child: Icon(icon, color: c, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: c,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditOptionsSheet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Edit Photo',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Advanced editing coming soon.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 20),
          _EditOption(
            icon: Icons.crop_rounded,
            label: 'Crop & Rotate',
            subtitle: 'Coming soon',
            isAvailable: false,
          ),
          _EditOption(
            icon: Icons.tune_rounded,
            label: 'Adjust Colors',
            subtitle: 'Coming soon',
            isAvailable: false,
          ),
          _EditOption(
            icon: Icons.filter_rounded,
            label: 'Filters',
            subtitle: 'Coming soon',
            isAvailable: false,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _EditOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final bool isAvailable;

  const _EditOption({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.isAvailable,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isAvailable ? 1.0 : 0.4,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.bgElevated,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.accent, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
