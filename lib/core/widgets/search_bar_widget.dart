import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class AnimatedSearchBar extends StatefulWidget {
  final VoidCallback onCancel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? initialQuery;

  const AnimatedSearchBar({
    super.key,
    required this.onCancel,
    this.onChanged,
    this.onSubmitted,
    this.initialQuery,
  });

  @override
  State<AnimatedSearchBar> createState() => _AnimatedSearchBarState();
}

class _AnimatedSearchBarState extends State<AnimatedSearchBar> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery ?? '');
    _focusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isFocused = _focusNode.hasFocus;
        });
      }
    });
    // Auto-focus when opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? const Color(0xFF9CA3AF);
    const double iconBoxWidth = 64.0;
    const double barHeight = 40.0;

    return SizedBox(
      height: barHeight,
      width: double.infinity,
      child: CustomPaint(
        painter: _SearchBarPainter(
          isFocused: _isFocused,
          brandColor: AppTheme.brandColor,
          iconBoxWidth: iconBoxWidth,
          fillColor: theme.cardColor,
          iconBoxFill: theme.colorScheme.surface,
          dividerColor: theme.dividerColor,
        ),
        child: Row(
          children: [
            // Text input field section
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 18, right: 4),
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  autofocus: true,
                  cursorColor: AppTheme.brandColor,
                  cursorHeight: 18,
                  textAlignVertical: TextAlignVertical.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w400,
                  ),
                  textInputAction: TextInputAction.search,
                  onChanged: (val) {
                    setState(() {});
                    widget.onChanged?.call(val);
                  },
                  onSubmitted: (val) {
                    FeedbackService.mediumImpact();
                    widget.onSubmitted?.call(val);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search',
                    hintStyle: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
            // Close (X) button positioned directly above previous screen's search button
            SizedBox(
              width: 44,
              height: barHeight,
              child: Center(
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.scaffoldBackgroundColor,
                    border: Border.all(
                      color: theme.dividerColor,
                      width: 1.0,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkResponse(
                      containedInkWell: true,
                      highlightShape: BoxShape.circle,
                      radius: 18,
                      customBorder: const CircleBorder(),
                      hoverColor: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                      splashColor: theme.colorScheme.onSurface.withValues(alpha: 0.12),
                      onTap: () {
                        FeedbackService.mediumImpact();
                        _controller.clear();
                        widget.onChanged?.call('');
                        widget.onCancel();
                      },
                      child: Center(
                        child: Icon(
                          Icons.close,
                          color: theme.colorScheme.onSurface,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Search icon button section
            SizedBox(
              width: iconBoxWidth,
              height: barHeight,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    FeedbackService.mediumImpact();
                    widget.onSubmitted?.call(_controller.text);
                    _focusNode.unfocus();
                  },
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(100),
                    bottomRight: Radius.circular(100),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.search,
                      color: theme.colorScheme.onSurface,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBarPainter extends CustomPainter {
  final bool isFocused;
  final Color brandColor;
  final double iconBoxWidth;
  final Color fillColor;
  final Color iconBoxFill;
  final Color dividerColor;

  _SearchBarPainter({
    required this.isFocused,
    required this.brandColor,
    required this.iconBoxWidth,
    required this.fillColor,
    required this.iconBoxFill,
    required this.dividerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.height / 2;
    final double splitX = size.width - iconBoxWidth;

    // 1. Draw outer shadow for the entire combined pill
    final RRect fullPill = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );
    canvas.drawShadow(
      Path()..addRRect(fullPill),
      Colors.black.withValues(alpha: 0.05),
      3.0,
      true,
    );

    // 2. Draw the Right Icon Box
    final RRect rightRRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(splitX, 0, iconBoxWidth, size.height),
      topRight: Radius.circular(radius),
      bottomRight: Radius.circular(radius),
    );

    final Paint rightFill = Paint()
      ..color = iconBoxFill
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rightRRect, rightFill);

    // 3. Draw the Left Text Field Box
    final RRect leftRRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, 0, splitX, size.height),
      topLeft: Radius.circular(radius),
      bottomLeft: Radius.circular(radius),
    );

    final Paint leftFill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawRRect(leftRRect, leftFill);

    // 4. Subtle vertical dividing line between left and right sections
    final Paint dividerPaint = Paint()
      ..color = dividerColor
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(splitX, 0), Offset(splitX, size.height), dividerPaint);

    // 5. Draw border around the ENTIRE pill
    final Paint pillStroke = Paint()
      ..color = isFocused ? brandColor : dividerColor
      ..strokeWidth = isFocused ? 1.2 : 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(fullPill, pillStroke);
  }

  @override
  bool shouldRepaint(covariant _SearchBarPainter oldDelegate) {
    return oldDelegate.isFocused != isFocused ||
        oldDelegate.brandColor != brandColor ||
        oldDelegate.iconBoxWidth != iconBoxWidth ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.iconBoxFill != iconBoxFill ||
        oldDelegate.dividerColor != dividerColor;
  }
}
