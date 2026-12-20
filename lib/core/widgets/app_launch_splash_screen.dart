import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class AppLaunchSplashScreen extends StatefulWidget {
  final VoidCallback onStartZoom;
  final VoidCallback onZoomComplete;
  final bool restrictSkipToLogo;
  final bool startFromMorphedLogo;

  const AppLaunchSplashScreen({
    super.key,
    required this.onStartZoom,
    required this.onZoomComplete,
    this.restrictSkipToLogo = false,
    this.startFromMorphedLogo = false,
  });

  @override
  State<AppLaunchSplashScreen> createState() => _AppLaunchSplashScreenState();
}

class _AppLaunchSplashScreenState extends State<AppLaunchSplashScreen>
    with TickerProviderStateMixin {
  // Entrance animations controller
  late final AnimationController _entranceController;
  late final Animation<double> _logoScaleAnim;
  late final Animation<double> _logoFadeAnim;
  late final Animation<Offset> _titleSlideAnim;
  late final Animation<double> _titleFadeAnim;
  late final List<Animation<Offset>> _wordSlideAnims;
  late final List<Animation<double>> _wordScaleAnims;
  late final List<Animation<double>> _wordTurnAnims;
  late final List<Animation<double>> _wordFadeAnims;
  late final Animation<double> _badgeScaleAnim;
  late final Animation<double> _badgeFadeAnim;

  // Zoom to full-screen animations controller
  late final AnimationController _zoomController;
  late final Animation<double> _contentFadeOut;
  late final Animation<double> _logoFadeOut;
  late final Animation<double> _zoomScale;
  late final Animation<double> _cornerRadiusProgress;
  late final Animation<double> _overlayFadeOut;

  // ALL 8 brand ticker words
  static const List<String> _cyclingWords = [
    'EASILY',
    'TRANSPARENTLY',
    'EFFORTLESSLY',
    'SEAMLESSLY',
    'INSTANTLY',
    'FAIRLY',
    'SMARTLY',
    'TOGETHER',
  ];

  static const List<String> _subtitleWords = [
    'Split',
    'expenses',
    'with',
    'friends',
  ];

  int _currentWordIndex = 0;
  Timer? _wordCycleTimer;
  bool _isZooming = false;
  bool _wasUserSkipped = false;
  bool _finalePlayed = false;
  int _lastEntranceHapticStage = -1;

  void _onEntranceHapticTick() {
    if (_isZooming || !_entranceController.isAnimating) return;
    final v = _entranceController.value;
    int stage = -1;
    if (v >= 0.87) {
      // (4) Initial ticker badge pop-in
      stage = 6;
    } else if (v >= 0.69) {
      // (3d) "friends" drop
      stage = 5;
    } else if (v >= 0.61) {
      // (3c) "with" drop
      stage = 4;
    } else if (v >= 0.53) {
      // (3b) "expenses" drop
      stage = 3;
    } else if (v >= 0.45) {
      // (3a) "Split" drop
      stage = 2;
    } else if (v >= 0.35) {
      // (2) "SplitBugs" title
      stage = 1;
    } else if (!widget.startFromMorphedLogo && v >= 0.22) {
      // (1) Logo pop-in on fresh launch
      stage = 0;
    }
    if (stage > _lastEntranceHapticStage) {
      _lastEntranceHapticStage = stage;
      final tier = (stage == 0 || stage == 1 || stage == 2 || stage == 4 || stage == 6)
          ? 'medium'
          : 'short';
      FeedbackService.playSplashPulse(tier);
    }
  }

  void _onZoomProgressHaptic() {
    if (_wasUserSkipped || _finalePlayed) return;
    if (_zoomController.value >= 0.72) {
      _finalePlayed = true;
      FeedbackService.playUnlockFinale();
    }
  }

  @override
  void initState() {
    super.initState();

    // 1. Entrance Controller (Choreographed sequential entrance: 2100ms)
    // Logo pop-in -> Title slide down -> Subtitle word-by-word slide down -> Badge pop-in
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    // 1. Logo pop-in animation (0ms to 520ms: 0.0 -> 0.248)
    _logoScaleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.248, curve: Curves.easeOutBack),
      ),
    );

    _logoFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.160, curve: Curves.easeOut),
      ),
    );

    // 2. SplitBugs Title slide down (520ms to 920ms: 0.248 -> 0.438)
    _titleSlideAnim = Tween<Offset>(
      begin: const Offset(0, -0.65),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.248, 0.438, curve: Curves.easeOutCubic),
      ),
    );

    _titleFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.248, 0.380, curve: Curves.easeOut),
      ),
    );

    // 3. "Split expenses with friends" - Word-by-word bouncy drop with micro-tilt (920ms to 1670ms: 0.438 -> 0.795)
    _wordSlideAnims = [];
    _wordScaleAnims = [];
    _wordTurnAnims = [];
    _wordFadeAnims = [];
    const wordStartIntervals = [0.438, 0.510, 0.581, 0.652];
    const wordEndIntervals = [0.581, 0.652, 0.724, 0.795];
    const wordFadeEnds = [0.548, 0.619, 0.690, 0.762];

    for (int i = 0; i < _subtitleWords.length; i++) {
      _wordSlideAnims.add(
        Tween<Offset>(
          begin: const Offset(0, -0.95),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Interval(wordStartIntervals[i], wordEndIntervals[i], curve: Curves.easeOutBack),
          ),
        ),
      );

      _wordScaleAnims.add(
        Tween<double>(begin: 0.68, end: 1.0).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Interval(wordStartIntervals[i], wordEndIntervals[i], curve: Curves.easeOutBack),
          ),
        ),
      );

      _wordTurnAnims.add(
        Tween<double>(
          begin: i.isEven ? -0.010 : 0.010,
          end: 0.0,
        ).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Interval(wordStartIntervals[i], wordEndIntervals[i], curve: Curves.easeOutCubic),
          ),
        ),
      );

      _wordFadeAnims.add(
        Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Interval(wordStartIntervals[i], wordFadeEnds[i], curve: Curves.easeOut),
          ),
        ),
      );
    }

    // 4. Badge pop-in reveal after subtitle words settle (1670ms to 2070ms: 0.795 -> 0.986)
    _badgeScaleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.795, 0.986, curve: Curves.easeOutBack),
      ),
    );

    _badgeFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.795, 0.930, curve: Curves.easeOut),
      ),
    );

    // 2. Zoom Controller (Fullscreen expansion after cycling through ALL 8 words)
    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _contentFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeInCubic),
      ),
    );

    _logoFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.0, 0.28, curve: Curves.easeInCubic),
      ),
    );

    _zoomScale = Tween<double>(begin: 1.0, end: 28.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.08, 0.85, curve: Cubic(0.22, 1.0, 0.36, 1.0)),
      ),
    );

    _cornerRadiusProgress = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.10, 0.70, curve: Curves.easeInOut),
      ),
    );

    _overlayFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomController,
        curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
      ),
    );

    _zoomController.addListener(_onZoomProgressHaptic);
    _zoomController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onZoomComplete();
      }
    });

    // Start entrance, then cycle through ALL 8 words
    if (widget.startFromMorphedLogo) {
      _entranceController.value = 0.248;
      _lastEntranceHapticStage = 0;
      // (1) Reached splash resting position after moving down from unlock
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isZooming) {
          FeedbackService.playSplashPulse('medium');
        }
      });
    }
    _entranceController.addListener(_onEntranceHapticTick);
    _entranceController.forward().then((_) {
      if (mounted) {
        _startWordCyclingSequence();
      }
    });
  }

  void _startWordCyclingSequence() {
    // Show each word with the vertical spinning transition.
    // Cycles through ALL 8 words in order:
    // 'EASILY', 'TRANSPARENTLY', 'EFFORTLESSLY', 'SEAMLESSLY', 'INSTANTLY', 'FAIRLY', 'SMARTLY', 'TOGETHER'
    _wordCycleTimer = Timer.periodic(const Duration(milliseconds: 750), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_currentWordIndex < _cyclingWords.length - 1) {
        final nextIndex = _currentWordIndex + 1;
        // (4) Vibrate strongly on every ticker word flip; heavy on 'TOGETHER'
        FeedbackService.playSplashPulse(
          nextIndex == _cyclingWords.length - 1 ? 'heavy' : 'medium',
        );
        setState(() {
          _currentWordIndex = nextIndex;
        });
      } else {
        // All 8 words have finished playing!
        timer.cancel();
        // Give the finale word 'TOGETHER' a moment (800ms) to shine before the zoom transition
        Future.delayed(const Duration(milliseconds: 800), () {
          if (!mounted || _isZooming) return;
          _triggerZoom();
        });
      }
    });
  }

  void _triggerZoom({bool fromUserTap = false}) {
    if (_isZooming) return;
    _wordCycleTimer?.cancel();
    if (_entranceController.isAnimating) {
      _entranceController.stop();
    }
    if (fromUserTap) {
      _wasUserSkipped = true;
      FeedbackService.heavyImpact();
    } else {
      FeedbackService.playSplashPulse('medium');
    }
    setState(() {
      _isZooming = true;
    });
    widget.onStartZoom();
    _zoomController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _wordCycleTimer?.cancel();
    _entranceController.removeListener(_onEntranceHapticTick);
    _zoomController.removeListener(_onZoomProgressHaptic);
    _entranceController.dispose();
    _zoomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;

    return AnimatedBuilder(
      animation: Listenable.merge([_entranceController, _zoomController]),
      builder: (context, _) {
        final overlayOpacity = _isZooming ? _overlayFadeOut.value : 1.0;
        final contentOpacity = _isZooming ? _contentFadeOut.value : 1.0;
        final logoInnerOpacity = _isZooming ? _logoFadeOut.value : 1.0;
        final scale = _isZooming ? _zoomScale.value : _logoScaleAnim.value;
        final cornerProgress = _isZooming ? _cornerRadiusProgress.value : 1.0;

        return Opacity(
          opacity: overlayOpacity.clamp(0.0, 1.0),
          child: Material(
            color: theme.scaffoldBackgroundColor,
            child: Scaffold(
              backgroundColor: theme.scaffoldBackgroundColor,
              body: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.restrictSkipToLogo ? null : () => _triggerZoom(fromUserTap: true), // Tap anywhere allowed only on fresh launch / refresh
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(flex: 2),

                        // 1. Centered Pop-In Logo Badge (Zooming squircle during exit)
                        Center(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _triggerZoom(fromUserTap: true),
                            child: Transform.scale(
                              scale: scale,
                              child: FadeTransition(
                                opacity: _logoFadeAnim,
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
                                    opacity: logoInnerOpacity.clamp(0.0, 1.0),
                                    child: SvgPicture.asset(
                                      Theme.of(context).brightness == Brightness.dark
                                          ? 'assets/images/logo-symbol-dark.svg'
                                          : 'assets/images/logo-symbol.svg',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // 2. Texts & Spinning Ticker
                        Opacity(
                          opacity: contentOpacity.clamp(0.0, 1.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // "SplitBugs" title with slide down
                              SlideTransition(
                                position: _titleSlideAnim,
                                child: FadeTransition(
                                  opacity: _titleFadeAnim,
                                  child: Text(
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
                                ),
                              ),

                              const SizedBox(height: 14),

                              // "Split expenses with friends" - Word-by-word bouncy drop
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (int i = 0; i < _subtitleWords.length; i++) ...[
                                    SlideTransition(
                                      position: _wordSlideAnims[i],
                                      child: ScaleTransition(
                                        scale: _wordScaleAnims[i],
                                        child: RotationTransition(
                                          turns: _wordTurnAnims[i],
                                          child: FadeTransition(
                                            opacity: _wordFadeAnims[i],
                                            child: Text(
                                              _subtitleWords[i],
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                                color: secondaryTextColor,
                                                decoration: TextDecoration.none,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (i < _subtitleWords.length - 1)
                                      const SizedBox(width: 5),
                                  ],
                                ],
                              ),

                              const SizedBox(height: 12),

                              // 3. Spinning Ticker Badge (Cycles through ALL 8 words)
                              ScaleTransition(
                                scale: _badgeScaleAnim,
                                child: FadeTransition(
                                  opacity: _badgeFadeAnim,
                                  child: SizedBox(
                                    height: 38,
                                    child: Center(
                                      child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 420),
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
          ),
        );
      },
    );
  }
}
