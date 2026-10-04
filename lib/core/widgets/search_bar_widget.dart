import 'package:flutter/material.dart';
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
    const double iconBoxWidth = 52.0;
    const double barHeight = 40.0;

    return Row(
      children: [
        // Main search pill
        Expanded(
          child: SizedBox(
            height: barHeight,
            child: CustomPaint(
              painter: _SearchBarPainter(
                isFocused: _isFocused,
                brandColor: AppTheme.brandColor,
                iconBoxWidth: iconBoxWidth,
              ),
              child: Row(
                children: [
                  // Text input field section
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 18, right: 12),
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        autofocus: true, // Fix: Ensure keyboard pops up instantly on mobile
                        cursorColor: AppTheme.brandColor,
                        cursorHeight: 18,
                        textAlignVertical: TextAlignVertical.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFF1F1F1F),
                          fontWeight: FontWeight.w400,
                        ),
                        textInputAction: TextInputAction.search,
                        onChanged: (val) {
                          setState(() {});
                          widget.onChanged?.call(val);
                        },
                        onSubmitted: (val) {
                          widget.onSubmitted?.call(val);
                        },
                        decoration: const InputDecoration(
                          hintText: 'Search',
                          hintStyle: TextStyle(
                            color: Color(0xFF9CA3AF),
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
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),
                  // Crisp 1px vertical divider
                  Container(
                    width: 1,
                    height: double.infinity,
                    color: _isFocused 
                        ? AppTheme.brandColor.withValues(alpha: 0.3) 
                        : const Color(0xFFE5E7EB),
                  ),
                  // Search icon button section with light gray background
                  SizedBox(
                    width: iconBoxWidth,
                    height: barHeight,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          // Submits search and dismisses keyboard, keeps text!
                          widget.onSubmitted?.call(_controller.text);
                          _focusNode.unfocus();
                        },
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(100),
                          bottomRight: Radius.circular(100),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.search,
                            color: Color(0xFF374151),
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Large circular X button with responsive, perfectly circular hover hit box
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFE5E7EB),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: const Color(0xFFF3F4F6),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkResponse(
              containedInkWell: true,
              highlightShape: BoxShape.circle,
              radius: 20,
              customBorder: const CircleBorder(),
              onTap: () {
                _controller.clear();
                widget.onChanged?.call('');
                widget.onCancel();
              },
              hoverColor: Colors.black.withValues(alpha: 0.12),
              splashColor: Colors.black.withValues(alpha: 0.18),
              child: const Center(
                child: Icon(
                  Icons.close,
                  color: Color(0xFF1F1F1F),
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchBarPainter extends CustomPainter {
  final bool isFocused;
  final Color brandColor;
  final double iconBoxWidth;

  _SearchBarPainter({
    required this.isFocused,
    required this.brandColor,
    required this.iconBoxWidth,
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

    // 2. Draw the Right Icon Box (Light grey background with rounded right cap)
    final RRect rightRRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(splitX, 0, iconBoxWidth, size.height),
      topRight: Radius.circular(radius),
      bottomRight: Radius.circular(radius),
    );

    final Paint rightFill = Paint()
      ..color = const Color(0xFFF9FAFB)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rightRRect, rightFill);

    final Paint rightStroke = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rightRRect, rightStroke);

    // 3. Draw the Left Text Field Box (White background with rounded left cap)
    final RRect leftRRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, 0, splitX, size.height),
      topLeft: Radius.circular(radius),
      bottomLeft: Radius.circular(radius),
    );

    final Paint leftFill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawRRect(leftRRect, leftFill);

    // 4. Draw Left Text Field Border (Purple if focused, subtle grey if unfocused)
    // Note: Because this is drawn after the right box, the vertical divider line
    // is cleanly drawn with the left box's stroke (purple on focus), matching the 3rd screenshot!
    final Paint leftStroke = Paint()
      ..color = isFocused ? brandColor : const Color(0xFFE5E7EB)
      ..strokeWidth = isFocused ? 2.0 : 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(leftRRect, leftStroke);
  }

  @override
  bool shouldRepaint(covariant _SearchBarPainter oldDelegate) {
    return oldDelegate.isFocused != isFocused || oldDelegate.brandColor != brandColor;
  }
}
