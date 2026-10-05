import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class AppLaunchSplashScreen extends StatefulWidget {
  final VoidCallback onStartZoom;
  final VoidCallback onZoomComplete;

  const AppLaunchSplashScreen({
    super.key,
    required this.onStartZoom,
    required this.onZoomComplete,
  });

  @override
  State<AppLaunchSplashScreen> createState() => _AppLaunchSplashScreenState();
}

class _AppLaunchSplashScreenState extends State<AppLaunchSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _zoomController;

  late final Animation<double> _contentFadeOut;
  late final Animation<double> _logoFadeOut;
  late final Animation<double> _zoomScale;
  late final Animation<double> _cornerRadiusProgress;
  late final Animation<double> _overlayFadeOut;

  static const List<String> _cyclingWords = [
    'EASILY',
    'TRANSPARENTLY',
    'EFFORTLESSLY',
    'SEAMLESSLY',
  ];

  int _currentWordIndex = 0;
  Timer? _wordCycleTimer;
  bool _isZooming = false;

  @override
  void initState() {
    super.initState();

    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    // Fade out text elements smoothly
    _contentFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeInCubic),
      ),
    );

    // Inner logo fades out quickly
    _logoFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.0, 0.28, curve: Curves.easeInCubic),
      ),
    );

    // White squircle zooms out to full screen (1.0 -> 26.0)
    _zoomScale = Tween<double>(begin: 1.0, end: 26.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.08, 0.85, curve: Cubic(0.22, 1.0, 0.36, 1.0)),
      ),
    );

    // Corners flatten out
    _cornerRadiusProgress = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.10, 0.70, curve: Curves.easeInOut),
      ),
    );

    // Overlay fades out at the very end to seamlessly reveal the app underneath
    _overlayFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
      ),
    );

    _zoomController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onZoomComplete();
      }
    });

    _startWordCyclingSequence();
  }

  void _startWordCyclingSequence() {
    // Show each word with the vertical spinning transition.
    // After all 4 words ('EASILY', 'TRANSPARENTLY', 'EFFORTLESSLY', 'SEAMLESSLY') have appeared,
    // trigger the zoom animation into the groups screen!
    _wordCycleTimer = Timer.periodic(const Duration(milliseconds: 700), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_currentWordIndex < _cyclingWords.length - 1) {
        setState(() {
          _currentWordIndex++;
        });
      } else {
        // All words have been shown! Stop cycling and launch the zoom transition
        timer.cancel();
        // Give the last word 'SEAMLESSLY' a moment (800ms) to rest before zooming
        Future.delayed(const Duration(milliseconds: 800), () {
          if (!mounted) return;
          setState(() {
            _isZooming = true;
          });
          widget.onStartZoom();
          _zoomController.forward();
        });
      }
    });
  }

  @override
  void dispose() {
    _wordCycleTimer?.cancel();
    _zoomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;

    return AnimatedBuilder(
      animation: _zoomController,
      builder: (context, _) {
        final overlayOpacity = _isZooming ? _overlayFadeOut.value : 1.0;
        final contentOpacity = _isZooming ? _contentFadeOut.value : 1.0;
        final logoOpacity = _isZooming ? _logoFadeOut.value : 1.0;
        final scale = _isZooming ? _zoomScale.value : 1.0;
        final cornerProgress = _isZooming ? _cornerRadiusProgress.value : 1.0;

        return Opacity(
          opacity: overlayOpacity.clamp(0.0, 1.0),
          child: Material(
            color: theme.scaffoldBackgroundColor,
            child: Scaffold(
              backgroundColor: theme.scaffoldBackgroundColor,
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(flex: 2),

                      // Centered Zooming Squircle Badge
                      Center(
                        child: Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 104,
                            height: 104,
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(28 * cornerProgress),
                              border: Border.all(
                                color: theme.dividerColor.withValues(
                                  alpha: (cornerProgress * 0.8).clamp(0.0, 1.0),
                                ),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.05 * cornerProgress,
                                  ),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Opacity(
                              opacity: logoOpacity.clamp(0.0, 1.0),
                              child: SvgPicture.asset(
                                'assets/images/logo-symbol.svg',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Texts & Spinning Ticker with fade out
                      Opacity(
                        opacity: contentOpacity.clamp(0.0, 1.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'SplitBugs',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                                letterSpacing: -0.6,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Split expenses with friends',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: secondaryTextColor,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 38,
                              child: Center(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 500),
                                  switchInCurve: Curves.easeInOutCubic,
                                  switchOutCurve: Curves.easeInOutCubic,
                                  transitionBuilder: (Widget child, Animation<double> animation) {
                                    final isIncoming = child.key == ValueKey<int>(_currentWordIndex);
                                    final inAnimation = Tween<Offset>(
                                      begin: const Offset(0.0, 1.25),
                                      end: Offset.zero,
                                    ).animate(CurvedAnimation(
                                      parent: animation,
                                      curve: Curves.easeInOutCubic,
                                    ));
                                    final outAnimation = Tween<Offset>(
                                      begin: const Offset(0.0, -1.25),
                                      end: Offset.zero,
                                    ).animate(CurvedAnimation(
                                      parent: animation,
                                      curve: Curves.easeInOutCubic,
                                    ));

                                    return ClipRect(
                                      child: SlideTransition(
                                        position: isIncoming ? inAnimation : outAnimation,
                                        child: FadeTransition(
                                          opacity: animation,
                                          child: child,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    key: ValueKey<int>(_currentWordIndex),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.brandColor.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppTheme.brandColor.withValues(alpha: 0.22),
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      _cyclingWords[_currentWordIndex],
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.4,
                                        color: AppTheme.brandColor,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 3),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
