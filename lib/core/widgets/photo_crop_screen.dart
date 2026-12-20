import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

/// Full-screen 1:1 square photo crop editor with bounded finite zoom (`1.0×`–`4.0×`),
/// immediate animated 90° clockwise rotation, pan clamping, and always-labeled controls.
class PhotoCropScreen extends StatefulWidget {
  final Uint8List imageBytes;
  final String title;

  const PhotoCropScreen({
    super.key,
    required this.imageBytes,
    required this.title,
  });

  static Future<Uint8List?> open(
    BuildContext context, {
    required Uint8List imageBytes,
    required String title,
  }) {
    return Navigator.of(context, rootNavigator: true).push<Uint8List?>(
      PageRouteBuilder<Uint8List?>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => PhotoCropScreen(
          imageBytes: imageBytes,
          title: title,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen>
    with SingleTickerProviderStateMixin {
  static const double _minZoom = 1.0;
  static const double _maxZoom = 4.0;
  static const Color _editorBg = Color(0xFF0E1015);
  static const Color _panelBg = Color(0xFF161922);

  ui.Image? _decodedImage;
  bool _decodeFailed = false;
  bool _isSaving = false;
  bool _isInteracting = false;

  double _zoom = 1.0;
  Offset _pan = Offset.zero;
  int _quarterTurns = 0;

  double _gestureStartZoom = 1.0;
  Offset _gestureStartFocal = Offset.zero;
  Offset _gestureStartPan = Offset.zero;
  double _lastViewportCropSize = 300.0;

  late final AnimationController _rotateController;
  late Animation<double> _angleAnim;
  double _currentAngleRad = 0.0;

  @override
  void initState() {
    super.initState();
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _angleAnim = const AlwaysStoppedAnimation<double>(0.0);
    _decodeImage();
  }

  @override
  void dispose() {
    _rotateController.dispose();
    _decodedImage?.dispose();
    super.dispose();
  }

  Future<void> _decodeImage() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.imageBytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() {
        _decodedImage = frame.image;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _decodeFailed = true);
      }
    }
  }

  ({double effW, double effH}) _effectiveDims(ui.Image img, int turns) {
    final w = img.width.toDouble();
    final h = img.height.toDouble();
    return (turns % 2 != 0) ? (effW: h, effH: w) : (effW: w, effH: h);
  }

  double _coverScaleFor(ui.Image img, double cropSize, int turns) {
    final dims = _effectiveDims(img, turns);
    return math.max(cropSize / dims.effW, cropSize / dims.effH);
  }

  Offset _clampPan(Offset rawPan, ui.Image img, double cropSize, double zoom, int turns) {
    final dims = _effectiveDims(img, turns);
    final totalScale = _coverScaleFor(img, cropSize, turns) * zoom;
    final maxDx = math.max(0.0, (dims.effW * totalScale - cropSize) * 0.5);
    final maxDy = math.max(0.0, (dims.effH * totalScale - cropSize) * 0.5);
    return Offset(
      rawPan.dx.clamp(-maxDx, maxDx),
      rawPan.dy.clamp(-maxDy, maxDy),
    );
  }

  void _setZoom(double targetZoom) {
    final img = _decodedImage;
    if (img == null) return;
    final nextZoom = targetZoom.clamp(_minZoom, _maxZoom);
    final ratio = _zoom > 0 ? nextZoom / _zoom : 1.0;
    final scaledPan = _pan * ratio;
    setState(() {
      _zoom = nextZoom;
      _pan = _clampPan(scaledPan, img, _lastViewportCropSize, nextZoom, _quarterTurns);
    });
  }

  void _rotate90Clockwise() {
    final img = _decodedImage;
    if (img == null || _isSaving) return;
    FeedbackService.selectionClick();
    final start = _currentAngleRad;
    final nextTurns = _quarterTurns + 1;
    final target = nextTurns * (math.pi / 2);

    // Rotate existing pan offset 90 degrees clockwise cleanly along with image
    final rotatedPan = Offset(-_pan.dy, _pan.dx);

    _rotateController.stop();
    _angleAnim = Tween<double>(begin: start, end: target).animate(
      CurvedAnimation(parent: _rotateController, curve: Curves.easeOutCubic),
    )..addListener(() {
        if (mounted) {
          setState(() => _currentAngleRad = _angleAnim.value);
        }
      });

    setState(() {
      _quarterTurns = nextTurns;
      _pan = _clampPan(
        rotatedPan,
        img,
        _lastViewportCropSize,
        _zoom,
        nextTurns,
      );
    });
    _rotateController.forward(from: 0.0);
  }

  void _stepScalePreset() {
    final img = _decodedImage;
    if (img == null || _isSaving) return;
    FeedbackService.selectionClick();
    final double target;
    if (_zoom < 1.45) {
      target = 1.5;
    } else if (_zoom < 2.45) {
      target = 2.5;
    } else {
      target = 1.0;
    }
    _setZoom(target);
  }

  void _resetTransform() {
    if (_decodedImage == null || _isSaving) return;
    FeedbackService.selectionClick();
    _rotateController.stop();
    final start = _currentAngleRad;
    final targetTurnBase = (_quarterTurns ~/ 4) * 4;
    final targetAngle = targetTurnBase * (math.pi / 2);
    if ((start - targetAngle).abs() > 0.001) {
      _angleAnim = Tween<double>(begin: start, end: targetAngle).animate(
        CurvedAnimation(parent: _rotateController, curve: Curves.easeOutCubic),
      )..addListener(() {
          if (mounted) {
            setState(() => _currentAngleRad = _angleAnim.value);
          }
        });
      _rotateController.forward(from: 0.0);
    }
    setState(() {
      _zoom = 1.0;
      _pan = Offset.zero;
      _quarterTurns = targetTurnBase;
      if ((start - targetAngle).abs() <= 0.001) {
        _currentAngleRad = targetAngle;
      }
    });
  }

  Future<Uint8List?> _renderSquareOutput(double outputSide) async {
    final img = _decodedImage;
    if (img == null) return null;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, outputSide, outputSide));
    final cropSize = _lastViewportCropSize;
    final ratio = outputSide / cropSize;
    final totalScale = _coverScaleFor(img, cropSize, _quarterTurns) * _zoom * ratio;

    canvas.save();
    canvas.translate(outputSide * 0.5 + _pan.dx * ratio, outputSide * 0.5 + _pan.dy * ratio);
    canvas.rotate(_quarterTurns * (math.pi / 2));
    canvas.scale(totalScale);
    canvas.drawImage(
      img,
      Offset(-img.width * 0.5, -img.height * 0.5),
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();

    final picture = recorder.endRecording();
    final outImg = await picture.toImage(outputSide.round(), outputSide.round());
    final byteData = await outImg.toByteData(format: ui.ImageByteFormat.png);
    outImg.dispose();
    picture.dispose();
    return byteData?.buffer.asUint8List();
  }

  Future<void> _onDone() async {
    if (_decodedImage == null || _isSaving) return;
    FeedbackService.mediumImpact();
    setState(() => _isSaving = true);
    try {
      var bytes = await _renderSquareOutput(640.0);
      if (bytes != null && bytes.lengthInBytes > 2.5 * 1024 * 1024) {
        bytes = await _renderSquareOutput(480.0);
      }
      if (!mounted) return;
      Navigator.of(context).pop(bytes);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _decodedImage;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _panelBg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _editorBg,
        body: SafeArea(
          bottom: true,
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _isSaving
                          ? null
                          : () {
                              FeedbackService.lightImpact();
                              Navigator.of(context).pop(null);
                            },
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
                      tooltip: 'Cancel',
                    ),
                    Expanded(
                      child: Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: (img == null || _isSaving) ? null : _onDone,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.brandColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppTheme.brandColor.withValues(alpha: 0.35),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Done',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                    ),
                  ],
                ),
              ),

              // Square Crop Viewport
              Expanded(
                child: _decodeFailed
                    ? const Center(
                        child: Text(
                          'Unable to decode image',
                          style: TextStyle(color: Colors.white70, fontSize: 15),
                        ),
                      )
                    : img == null
                        ? const Center(
                            child: CircularProgressIndicator(color: AppTheme.brandColor),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final availW = constraints.maxWidth;
                              final availH = constraints.maxHeight;
                              final cropSize =
                                  math.min(availW - 36, availH - 28).clamp(180.0, 420.0);
                              _lastViewportCropSize = cropSize;
                              final cropRect = Rect.fromCenter(
                                center: Offset(availW * 0.5, availH * 0.5),
                                width: cropSize,
                                height: cropSize,
                              );
                              final totalScale =
                                  _coverScaleFor(img, cropSize, _quarterTurns) * _zoom;

                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onScaleStart: (details) {
                                  _gestureStartZoom = _zoom;
                                  _gestureStartFocal = details.localFocalPoint;
                                  _gestureStartPan = _pan;
                                  setState(() => _isInteracting = true);
                                },
                                onScaleUpdate: (details) {
                                  final nextZoom =
                                      (_gestureStartZoom * details.scale).clamp(_minZoom, _maxZoom);
                                  final zoomRatio = nextZoom / _gestureStartZoom;
                                  final focalDelta =
                                      details.localFocalPoint - _gestureStartFocal;
                                  final rawPan = (_gestureStartPan * zoomRatio) + focalDelta;
                                  setState(() {
                                    _zoom = nextZoom;
                                    _pan = _clampPan(
                                      rawPan,
                                      img,
                                      cropSize,
                                      nextZoom,
                                      _quarterTurns,
                                    );
                                  });
                                },
                                onScaleEnd: (_) {
                                  setState(() => _isInteracting = false);
                                },
                                child: CustomPaint(
                                  size: Size(availW, availH),
                                  painter: _CropViewportPainter(
                                    image: img,
                                    cropRect: cropRect,
                                    pan: _pan,
                                    totalScale: totalScale,
                                    angleRad: _currentAngleRad,
                                    isInteracting: _isInteracting,
                                  ),
                                ),
                              );
                            },
                          ),
              ),

              // Bottom Control Panel: bounded Scale slider + always-labeled controls
              Container(
                decoration: BoxDecoration(
                  color: _panelBg,
                  border: Border(
                    top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Bounded Scale Slider with explicit start (1.0×) and end (4.0×) bounds
                    Row(
                      children: [
                        const Text(
                          '1.0×',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: AppTheme.brandColor,
                              inactiveTrackColor: Colors.white.withValues(alpha: 0.16),
                              thumbColor: Colors.white,
                              overlayColor: AppTheme.brandColor.withValues(alpha: 0.22),
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                            ),
                            child: Slider(
                              value: _zoom.clamp(_minZoom, _maxZoom),
                              min: _minZoom,
                              max: _maxZoom,
                              onChanged: img == null
                                  ? null
                                  : (v) {
                                      setState(() => _isInteracting = true);
                                      _setZoom(v);
                                    },
                              onChangeEnd: (_) {
                                FeedbackService.selectionClick();
                                setState(() => _isInteracting = false);
                              },
                            ),
                          ),
                        ),
                        const Text(
                          '4.0×',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Always-visible action labels below icons (Scale, Rotate, Reset)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _CropActionButton(
                          icon: Icons.zoom_in_rounded,
                          label: 'Scale · ${_zoom.toStringAsFixed(1)}×',
                          isActive: true,
                          onTap: _stepScalePreset,
                        ),
                        _CropActionButton(
                          icon: Icons.rotate_right_rounded,
                          label: 'Rotate',
                          isActive: (_quarterTurns % 4) != 0,
                          onTap: _rotate90Clockwise,
                        ),
                        _CropActionButton(
                          icon: Icons.refresh_rounded,
                          label: 'Reset',
                          isActive: false,
                          onTap: _resetTransform,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CropActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _CropActionButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isActive ? AppTheme.brandColor : Colors.white.withValues(alpha: 0.85);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: fg, size: 24),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CropViewportPainter extends CustomPainter {
  final ui.Image image;
  final Rect cropRect;
  final Offset pan;
  final double totalScale;
  final double angleRad;
  final bool isInteracting;

  const _CropViewportPainter({
    required this.image,
    required this.cropRect,
    required this.pan,
    required this.totalScale,
    required this.angleRad,
    required this.isInteracting,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // Draw transformed photo centered around the crop frame
    canvas.save();
    canvas.translate(cropRect.center.dx + pan.dx, cropRect.center.dy + pan.dy);
    canvas.rotate(angleRad);
    canvas.scale(totalScale);
    canvas.drawImage(
      image,
      Offset(-image.width * 0.5, -image.height * 0.5),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();

    // Scrim outside the square crop frame
    final scrimPath = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRect(cropRect),
    );
    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: isInteracting ? 0.52 : 0.68),
    );

    // Crisp square border + subtle 3x3 thirds grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: isInteracting ? 0.42 : 0.18)
      ..strokeWidth = 0.8;
    for (int i = 1; i <= 2; i++) {
      final dx = cropRect.left + cropRect.width * (i / 3.0);
      canvas.drawLine(Offset(dx, cropRect.top), Offset(dx, cropRect.bottom), gridPaint);
      final dy = cropRect.top + cropRect.height * (i / 3.0);
      canvas.drawLine(Offset(cropRect.left, dy), Offset(cropRect.right, dy), gridPaint);
    }

    canvas.drawRect(
      cropRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Corner accent brackets
    const cornerLen = 18.0;
    final bracketPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.square;

    // Top-left
    canvas.drawLine(cropRect.topLeft, cropRect.topLeft + const Offset(cornerLen, 0), bracketPaint);
    canvas.drawLine(cropRect.topLeft, cropRect.topLeft + const Offset(0, cornerLen), bracketPaint);
    // Top-right
    canvas.drawLine(cropRect.topRight, cropRect.topRight + const Offset(-cornerLen, 0), bracketPaint);
    canvas.drawLine(cropRect.topRight, cropRect.topRight + const Offset(0, cornerLen), bracketPaint);
    // Bottom-left
    canvas.drawLine(cropRect.bottomLeft, cropRect.bottomLeft + const Offset(cornerLen, 0), bracketPaint);
    canvas.drawLine(cropRect.bottomLeft, cropRect.bottomLeft + const Offset(0, -cornerLen), bracketPaint);
    // Bottom-right
    canvas.drawLine(cropRect.bottomRight, cropRect.bottomRight + const Offset(-cornerLen, 0), bracketPaint);
    canvas.drawLine(cropRect.bottomRight, cropRect.bottomRight + const Offset(0, -cornerLen), bracketPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CropViewportPainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.cropRect != cropRect ||
        oldDelegate.pan != pan ||
        oldDelegate.totalScale != totalScale ||
        oldDelegate.angleRad != angleRad ||
        oldDelegate.isInteracting != isInteracting;
  }
}
