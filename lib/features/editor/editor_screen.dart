import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../ads/banner_ad.dart';
import '../../core/theme/app_theme.dart';
import 'save_screen.dart';

class EditorScreen extends ConsumerStatefulWidget {
  final String imagePath;
  const EditorScreen({super.key, required this.imagePath});

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  img.Image? _original;
  Uint8List? _currentBytes;
  bool _loading = true;

  int _rotation = 0;
  bool _flipped = false;
  int _filterIndex = 0;
  double _brightness = 0;
  double _contrast = 0;
  double _saturation = 0;
  double _warmth = 0;
  double _vignette = 0;

  int? _activeTool;

  // Cached filter thumbnails
  List<Uint8List?> _filterThumbs = List.filled(15, null);
  bool _thumbsReady = false;

  static const List<_FilterDef> _filters = [
    _FilterDef('Original', Icons.image),
    _FilterDef('Grayscale', Icons.filter_1),
    _FilterDef('Sepia', Icons.filter_2),
    _FilterDef('Negative', Icons.filter_3),
    _FilterDef('Vintage', Icons.filter_4),
    _FilterDef('Warm', Icons.filter_5),
    _FilterDef('Cool', Icons.filter_6),
    _FilterDef('Dramatic', Icons.filter_7),
    _FilterDef('Fade', Icons.filter_8),
    _FilterDef('Nocturne', Icons.filter_9),
    _FilterDef('Boost', Icons.filter_9_plus),
    _FilterDef('Pastel', Icons.filter_b_and_w),
    _FilterDef('Noir', Icons.filter_hdr),
    _FilterDef('Retro', Icons.filter_tilt_shift),
    _FilterDef('Dream', Icons.blur_on),
  ];

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final bytes = await File(widget.imagePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded != null && mounted) {
      setState(() {
        _original = decoded;
        _currentBytes = bytes;
        _loading = false;
      });
      _generateThumbnails();
    }
  }

  Future<void> _generateThumbnails() async {
    if (_original == null) return;
    final thumb = img.copyResize(_original!, width: 48);
    final results = <Uint8List?>[];

    for (int i = 0; i < _filters.length; i++) {
      var filtered = img.Image.from(thumb);
      if (i >= 1) filtered = _applyFilterToImage(filtered, i);
      final png = Uint8List.fromList(img.encodePng(filtered));
      results.add(png);
    }

    if (mounted) {
      setState(() {
        _filterThumbs = results;
        _thumbsReady = true;
      });
    }
  }

  img.Image _applyFilterToImage(img.Image image, int index) {
    switch (index) {
      case 1:
        return img.grayscale(image);
      case 2:
        return img.sepia(image);
      case 3:
        return img.invert(image);
      case 4:
        return _vintage(image);
      case 5:
        return _warmFilter(image);
      case 6:
        return _coolFilter(image);
      case 7:
        return _dramatic(image);
      case 8:
        return _fade(image);
      case 9:
        return _nocturne(image);
      case 10:
        return _boost(image);
      case 11:
        return _pastel(image);
      case 12:
        return _noir(image);
      case 13:
        return _retro(image);
      case 14:
        return _dream(image);
      default:
        return image;
    }
  }

  void _rebuild() {
    if (_original == null) return;
    var image = img.Image.from(_original!);

    if (_rotation != 0) {
      image = img.copyRotate(image, angle: _rotation * 90);
    }
    if (_flipped) {
      image = img.flipHorizontal(image);
    }

    image = _applyFilterToImage(image, _filterIndex);

    if (_brightness != 0 || _contrast != 0) {
      image = _adjustBC(image);
    }
    if (_saturation != 0) {
      image = _adjustSaturation(image);
    }
    if (_warmth != 0) {
      image = _adjustWarmth(image);
    }
    if (_vignette != 0) {
      image = _applyVignette(image);
    }

    setState(() =>
        _currentBytes = Uint8List.fromList(img.encodeJpg(image, quality: 95)));
  }

  // ─── Filter implementations ──────────────────────────────────────────

  img.Image _vintage(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        final gray = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).toInt();
        int red = (gray * 0.8 + p.r * 0.2).toInt();
        int gr = (gray * 0.8 + p.g * 0.2).toInt();
        int bl = (gray * 0.8 + p.b * 0.2).toInt();
        r.setPixelRgba(x, y, (red * 1.1).toInt().clamp(0, 255),
            gr.clamp(0, 255), (bl * 0.85).toInt().clamp(0, 255), 255);
      }
    }
    return r;
  }

  img.Image _warmFilter(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        r.setPixelRgba(x, y, (p.r * 1.15).toInt().clamp(0, 255), p.g.toInt(),
            (p.b * 0.8).toInt().clamp(0, 255), 255);
      }
    }
    return r;
  }

  img.Image _coolFilter(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        r.setPixelRgba(x, y, (p.r * 0.8).toInt().clamp(0, 255), p.g.toInt(),
            (p.b * 1.15).toInt().clamp(0, 255), 255);
      }
    }
    return r;
  }

  img.Image _dramatic(img.Image src) {
    final r = img.Image.from(src);
    final cf = 1.6;
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        int red = ((cf * (p.r.toInt() - 128) + 128) + 10).toInt().clamp(0, 255);
        int gr = ((cf * (p.g.toInt() - 128) + 128) + 10).toInt().clamp(0, 255);
        int bl = ((cf * (p.b.toInt() - 128) + 128) + 10).toInt().clamp(0, 255);
        r.setPixelRgba(x, y, red, gr, bl, 255);
      }
    }
    return r;
  }

  img.Image _fade(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        final gray = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).toInt();
        int red = (p.r * 0.6 + gray * 0.4).toInt();
        int gr = (p.g * 0.6 + gray * 0.4).toInt();
        int bl = (p.b * 0.6 + gray * 0.4).toInt();
        red = (red + 20).clamp(0, 255);
        gr = (gr + 20).clamp(0, 255);
        bl = (bl + 20).clamp(0, 255);
        r.setPixelRgba(x, y, red, gr, bl, 255);
      }
    }
    return r;
  }

  img.Image _nocturne(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        final gray = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).toInt();
        r.setPixelRgba(x, y, (gray * 0.7).toInt(), (gray * 0.8).toInt(),
            gray.clamp(0, 255), 255);
      }
    }
    return r;
  }

  img.Image _boost(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        final avg = (p.r + p.g + p.b) / 3;
        int red = (p.r + (p.r - avg) * 0.8).toInt().clamp(0, 255);
        int gr = (p.g + (p.g - avg) * 0.8).toInt().clamp(0, 255);
        int bl = (p.b + (p.b - avg) * 0.8).toInt().clamp(0, 255);
        r.setPixelRgba(x, y, red, gr, bl, 255);
      }
    }
    return r;
  }

  img.Image _pastel(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        int red = ((p.r * 0.7 + 255 * 0.3)).toInt().clamp(0, 255);
        int gr = ((p.g * 0.7 + 255 * 0.3)).toInt().clamp(0, 255);
        int bl = ((p.b * 0.7 + 255 * 0.3)).toInt().clamp(0, 255);
        r.setPixelRgba(x, y, red, gr, bl, 255);
      }
    }
    return r;
  }

  img.Image _noir(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        final gray = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).toInt();
        final highContrast = gray < 128
            ? (gray * 0.5).toInt()
            : (gray * 1.3).toInt().clamp(0, 255);
        r.setPixelRgba(x, y, highContrast, highContrast, highContrast, 255);
      }
    }
    return r;
  }

  img.Image _retro(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        final gray = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).toInt();
        int red = ((p.r * 0.5 + gray * 0.5) * 1.1).toInt().clamp(0, 255);
        int gr = ((p.g * 0.5 + gray * 0.5) * 0.9).toInt().clamp(0, 255);
        int bl = ((p.b * 0.5 + gray * 0.5) * 0.7).toInt().clamp(0, 255);
        r.setPixelRgba(x, y, red, gr, bl, 255);
      }
    }
    return r;
  }

  img.Image _dream(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        int red = ((p.r * 0.6 + 220 * 0.4)).toInt().clamp(0, 255);
        int gr = ((p.g * 0.6 + 220 * 0.4)).toInt().clamp(0, 255);
        int bl = ((p.b * 0.6 + 255 * 0.4)).toInt().clamp(0, 255);
        r.setPixelRgba(x, y, red, gr, bl, 255);
      }
    }
    return r;
  }

  // ─── Adjust tools ───────────────────────────────────────────────────

  img.Image _adjustBC(img.Image src) {
    final r = img.Image.from(src);
    final cf = (259.0 * (_contrast + 255.0)) / (255.0 * (259.0 - _contrast));
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        r.setPixelRgba(
          x,
          y,
          ((cf * (p.r.toInt() - 128) + 128) + _brightness)
              .toInt()
              .clamp(0, 255),
          ((cf * (p.g.toInt() - 128) + 128) + _brightness)
              .toInt()
              .clamp(0, 255),
          ((cf * (p.b.toInt() - 128) + 128) + _brightness)
              .toInt()
              .clamp(0, 255),
          255,
        );
      }
    }
    return r;
  }

  img.Image _adjustSaturation(img.Image src) {
    final r = img.Image.from(src);
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        final avg = (p.r + p.g + p.b) / 3;
        final f = 1 + _saturation / 100;
        r.setPixelRgba(
          x,
          y,
          (avg + (p.r - avg) * f).toInt().clamp(0, 255),
          (avg + (p.g - avg) * f).toInt().clamp(0, 255),
          (avg + (p.b - avg) * f).toInt().clamp(0, 255),
          255,
        );
      }
    }
    return r;
  }

  img.Image _adjustWarmth(img.Image src) {
    final r = img.Image.from(src);
    final w = _warmth / 100;
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final p = r.getPixel(x, y);
        int red = (p.r + 50 * w).toInt().clamp(0, 255);
        int bl = (p.b - 50 * w).toInt().clamp(0, 255);
        r.setPixelRgba(x, y, red, p.g.toInt(), bl, 255);
      }
    }
    return r;
  }

  img.Image _applyVignette(img.Image src) {
    final r = img.Image.from(src);
    final cx = r.width / 2;
    final cy = r.height / 2;
    final maxDist = math.sqrt(cx * cx + cy * cy);
    final strength = _vignette / 100;
    for (var y = 0; y < r.height; y++) {
      for (var x = 0; x < r.width; x++) {
        final dist = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
        final factor = 1.0 - (dist / maxDist) * strength;
        final p = r.getPixel(x, y);
        r.setPixelRgba(
          x,
          y,
          (p.r * factor).toInt().clamp(0, 255),
          (p.g * factor).toInt().clamp(0, 255),
          (p.b * factor).toInt().clamp(0, 255),
          255,
        );
      }
    }
    return r;
  }

  Future<void> _save() async {
    if (_currentBytes == null) return;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SaveScreen(imageBytes: _currentBytes!),
      ),
    );
    if (result == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _reset() {
    setState(() {
      _rotation = 0;
      _flipped = false;
      _filterIndex = 0;
      _brightness = 0;
      _contrast = 0;
      _saturation = 0;
      _warmth = 0;
      _vignette = 0;
      _activeTool = null;
    });
    _rebuild();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Edit', style: TextStyle(fontSize: 18)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reset,
            tooltip: 'Reset',
          ),
          SizedBox(
            width: 110,
            child: TextButton.icon(
              onPressed: _currentBytes != null ? _save : null,
              icon: const Icon(Icons.download_rounded, size: 20),
              label: const Text('Save', style: TextStyle(fontSize: 13)),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: context.colors.accent,
                disabledBackgroundColor: Colors.white12,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator()
                  : _currentBytes != null
                      ? InteractiveViewer(
                          child: Image.memory(
                            _currentBytes!,
                            fit: BoxFit.contain,
                          ),
                        )
                      : const Text('Failed to load',
                          style: TextStyle(color: Colors.white70)),
            ),
          ),
          if (_activeTool != null) _buildActiveTool(),

          // Toolbar and banner share ONE SafeArea. The banner insets itself
          // as well, but SafeArea is idempotent: once this outer one has
          // consumed the navigation inset the banner adds nothing - whereas
          // before, both inset separately and a dead gap the height of the
          // nav bar opened up between the toolbar and the ad. Wrapping them
          // also keeps the toolbar clear of the nav buttons while the ad is
          // still loading.
          SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildToolbar(),
                const BottomBannerAd(backgroundColor: Color(0xFF0A0A1A)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    const tools = [
      (Icons.rotate_right, 'Rotate'),
      (Icons.flip, 'Flip'),
      (Icons.filter_vintage, 'Filter'),
      (Icons.tune, 'Adjust'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A2E),
        border: Border(top: BorderSide(color: Color(0xFF2A2A4A))),
      ),
      // No SafeArea of its own: the toolbar and the banner share the single
      // SafeArea their parent Column wraps them in (see build), so the
      // navigation-bar inset is only ever applied once.
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tools.length, (i) {
          final active = _activeTool == i;
          return GestureDetector(
            onTap: () => setState(() => _activeTool = active ? null : i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: active
                    ? context.colors.accent.withOpacity(0.3)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tools[i].$1,
                      color: active ? context.colors.accent : Colors.white70,
                      size: 22),
                  const SizedBox(height: 2),
                  Text(tools[i].$2,
                      style: TextStyle(
                        color:
                            active ? context.colors.accent : Colors.white70,
                        fontSize: 11,
                      )),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildActiveTool() {
    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: Color(0xFF16213E),
        border: Border(top: BorderSide(color: Color(0xFF2A2A4A))),
      ),
      child: switch (_activeTool!) {
        0 => _buildRotateTool(),
        1 => _buildFlipTool(),
        2 => _buildFilterTool(),
        _ => _buildAdjustTool(),
      },
    );
  }

  Widget _buildRotateTool() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Rotate',
            style: TextStyle(color: Colors.white, fontSize: 14)),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _toolBtn(Icons.rotate_left, '90\xB0 L', () {
              setState(() => _rotation = (_rotation + 3) % 4);
              _rebuild();
            }),
            const SizedBox(width: 20),
            _toolBtn(Icons.rotate_right, '90\xB0 R', () {
              setState(() => _rotation = (_rotation + 1) % 4);
              _rebuild();
            }),
            const SizedBox(width: 20),
            _toolBtn(Icons.replay, '180\xB0', () {
              setState(() => _rotation = (_rotation + 2) % 4);
              _rebuild();
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildFlipTool() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Flip', style: TextStyle(color: Colors.white, fontSize: 14)),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _toolBtn(Icons.flip, 'H Flip', () {
              setState(() => _flipped = !_flipped);
              _rebuild();
            }),
            const SizedBox(width: 20),
            _toolBtn(Icons.flip_to_front, 'V Flip', () {
              setState(() => _flipped = !_flipped);
              _rebuild();
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterTool() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Filter',
            style: TextStyle(color: Colors.white, fontSize: 14)),
        const SizedBox(height: 10),
        SizedBox(
          height: 90,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            itemCount: _filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final selected = _filterIndex == i;
              return GestureDetector(
                onTap: () {
                  setState(() => _filterIndex = i);
                  _rebuild();
                },
                child: Container(
                  width: 68,
                  decoration: BoxDecoration(
                    color: selected
                        ? context.colors.accent.withOpacity(0.3)
                        : Colors.white10,
                    borderRadius: BorderRadius.circular(12),
                    border: selected
                        ? Border.all(color: context.colors.accent, width: 2)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: _thumbsReady && _filterThumbs[i] != null
                            ? Image.memory(
                                _filterThumbs[i]!,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                              )
                            : Icon(Icons.image,
                                color: Colors.white38, size: 28),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _filters[i].name,
                        style: TextStyle(
                          color:
                              selected ? context.colors.accent : Colors.white70,
                          fontSize: 9,
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAdjustTool() {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Adjust',
              style: TextStyle(color: Colors.white, fontSize: 14)),
          const SizedBox(height: 8),
          _adjSlider('Brightness', _brightness, -100, 100, (v) {
            setState(() => _brightness = v);
            _rebuild();
          }),
          _adjSlider('Contrast', _contrast, -100, 100, (v) {
            setState(() => _contrast = v);
            _rebuild();
          }),
          _adjSlider('Saturation', _saturation, -100, 100, (v) {
            setState(() => _saturation = v);
            _rebuild();
          }),
          _adjSlider('Warmth', _warmth, -100, 100, (v) {
            setState(() => _warmth = v);
            _rebuild();
          }),
          _adjSlider('Vignette', _vignette, 0, 100, (v) {
            setState(() => _vignette = v);
            _rebuild();
          }),
          TextButton(
            onPressed: () {
              setState(() {
                _brightness = 0;
                _contrast = 0;
                _saturation = 0;
                _warmth = 0;
                _vignette = 0;
              });
              _rebuild();
            },
            child: const Text('Reset All',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _adjSlider(String label, double value, double min, double max,
      ValueChanged<double> onChange) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
          Expanded(
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: 200,
              activeColor: context.colors.accent,
              inactiveColor: Colors.white24,
              onChanged: onChange,
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              value.toStringAsFixed(0),
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _FilterDef {
  final String name;
  final IconData icon;
  const _FilterDef(this.name, this.icon);
}
