import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Displays genuine OS-level Android `Toast.makeText` notifications on Android
/// and renders a root-overlay floating pill toast on web/desktop (visible above
/// all modal bottom sheets and dialogs).
class AndroidToastService {
  AndroidToastService._();

  static const MethodChannel _channel = MethodChannel('com.splitsbug/toast');
  static OverlayEntry? _activeOverlayEntry;
  static Timer? _overlayTimer;

  static Future<void> show(
    BuildContext? context,
    String message,
  ) async {
    final overlay = (context != null && context.mounted)
        ? Overlay.maybeOf(context, rootOverlay: true)
        : null;
    final messenger = (context != null && context.mounted)
        ? ScaffoldMessenger.maybeOf(context)
        : null;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod('showToast', {'message': message});
        return;
      } catch (_) {}
    }

    _showOverlayToastWithRefs(overlay, messenger, message);
  }

  /// For clipboard copy feedback: suppresses duplicate Toast on Android 13+
  /// where the OS already displays the system clipboard chip automatically.
  static Future<void> showClipboardFeedback(
    BuildContext? context,
    String message,
  ) async {
    final overlay = (context != null && context.mounted)
        ? Overlay.maybeOf(context, rootOverlay: true)
        : null;
    final messenger = (context != null && context.mounted)
        ? ScaffoldMessenger.maybeOf(context)
        : null;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod('showClipboardToast', {'message': message});
        return;
      } catch (_) {}
    }

    _showOverlayToastWithRefs(overlay, messenger, message);
  }

  static void _showOverlayToastWithRefs(
    OverlayState? overlay,
    ScaffoldMessengerState? messenger,
    String message,
  ) {
    if (overlay == null) {
      messenger?.clearSnackBars();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1800),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _overlayTimer?.cancel();
    if (_activeOverlayEntry?.mounted ?? false) {
      _activeOverlayEntry?.remove();
    }
    _activeOverlayEntry = null;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _FloatingPillToast(
        message: message,
        onDismissed: () {
          if (_activeOverlayEntry == entry) {
            _activeOverlayEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _activeOverlayEntry = entry;
    overlay.insert(entry);
  }
}

class _FloatingPillToast extends StatefulWidget {
  final String message;
  final VoidCallback onDismissed;

  const _FloatingPillToast({
    required this.message,
    required this.onDismissed,
  });

  @override
  State<_FloatingPillToast> createState() => _FloatingPillToastState();
}

class _FloatingPillToastState extends State<_FloatingPillToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeIn,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(_opacity);

    _controller.forward();
    _dismissTimer = Timer(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      _controller.reverse().then((_) {
        if (mounted) widget.onDismissed();
      });
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom + 36;
    return Positioned(
      left: 24,
      right: 24,
      bottom: bottomPad,
      child: IgnorePointer(
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: SlideTransition(
              position: _slide,
              child: FadeTransition(
                opacity: _opacity,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFF26262E),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.32),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 16,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
