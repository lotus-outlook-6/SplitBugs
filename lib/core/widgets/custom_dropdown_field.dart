import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class CustomDropdownField<T> extends StatefulWidget {
  final T value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T> onChanged;
  final double height;
  final double? menuWidth;
  final Widget Function(bool isOpen)? customTriggerBuilder;
  final BorderRadius? borderRadius;
  final BoxBorder? border;
  final int maxVisibleItems;
  final double itemHeight;
  final bool centerItems;

  const CustomDropdownField({
    Key? key,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.height = 52,
    this.menuWidth,
    this.customTriggerBuilder,
    this.borderRadius,
    this.border,
    this.maxVisibleItems = 5,
    this.itemHeight = 48.0,
    this.centerItems = false,
  }) : super(key: key);

  @override
  State<CustomDropdownField<T>> createState() => _CustomDropdownFieldState<T>();
}

class _CustomDropdownFieldState<T> extends State<CustomDropdownField<T>>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;
  final ScrollController _scrollController = ScrollController();

  late AnimationController _animController;
  late Animation<double> _expandAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _expandAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
  }

  @override
  void didUpdateWidget(CustomDropdownField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isOpen) {
      _overlayEntry?.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _scrollController.dispose();
    _removeOverlay();
    super.dispose();
  }

  void _toggleDropdown() {
    FeedbackService.selectionClick();
    if (_isOpen) {
      _closeDropdown();
    } else {
      _openDropdown();
    }
  }

  void _closeDropdown() {
    if (!_isOpen) return;
    setState(() {
      _isOpen = false;
    });
    _animController.reverse().then((_) {
      if (mounted && !_isOpen) {
        _removeOverlay();
      }
    });
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _openDropdown() {
    _animController.stop();
    _removeOverlay();
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);
    final width = widget.menuWidth ?? size.width;

    final visibleCount = widget.items.length > widget.maxVisibleItems
        ? widget.maxVisibleItems
        : widget.items.length;
    final menuHeight = visibleCount * widget.itemHeight;

    final screenHeight = MediaQuery.of(context).size.height;
    final spaceBelow = screenHeight - (offset.dy + size.height);
    final openUpwards = spaceBelow < (menuHeight + 20);

    final theme = Theme.of(this.context);

    setState(() {
      _isOpen = true;
    });

    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            // Barrier to catch taps outside
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeDropdown,
                child: const SizedBox.expand(),
              ),
            ),
            // Floating Dropdown Menu
            Positioned(
              width: width,
              child: CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                targetAnchor: openUpwards ? Alignment.topLeft : Alignment.bottomLeft,
                followerAnchor: openUpwards ? Alignment.bottomLeft : Alignment.topLeft,
                offset: Offset(0, openUpwards ? -4 : 4),
                child: Material(
                  color: Colors.transparent,
                  child: AnimatedBuilder(
                    animation: _animController,
                    builder: (context, child) {
                      return FadeTransition(
                        opacity: _fadeAnim,
                        child: ClipRect(
                          child: Align(
                            alignment: openUpwards
                                ? Alignment.bottomCenter
                                : Alignment.topCenter,
                            heightFactor: _expandAnim.value,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        border: Border.all(color: theme.dividerColor),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 12,
                            offset: Offset(0, openUpwards ? -4 : 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: widget.maxVisibleItems * widget.itemHeight,
                          ),
                          child: ScrollConfiguration(
                            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                            child: SingleChildScrollView(
                              controller: _scrollController,
                              physics: const ClampingScrollPhysics(),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: widget.items.map((item) {
                                  final isSelected = item == widget.value;
                                  return Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () {
                                        FeedbackService.selectionClick();
                                        widget.onChanged(item);
                                        _closeDropdown();
                                      },
                                      child: Container(
                                        height: widget.itemHeight,
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        alignment: widget.centerItems
                                            ? Alignment.center
                                            : Alignment.centerLeft,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppTheme.brandColor.withValues(alpha: 0.05)
                                              : Colors.transparent,
                                        ),
                                        child: Text(
                                          widget.itemLabel(item),
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                            color: theme.brightness == Brightness.dark ? Colors.white : Colors.black,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_overlayEntry!);
    _animController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.customTriggerBuilder != null) {
      return CompositedTransformTarget(
        link: _layerLink,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleDropdown,
          child: widget.customTriggerBuilder!(_isOpen),
        ),
      );
    }

    final effectiveRadius = widget.borderRadius ?? BorderRadius.circular(8);

    return CompositedTransformTarget(
      link: _layerLink,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleDropdown,
        child: Container(
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: effectiveRadius,
            border: Border.all(
              color: _isOpen ? AppTheme.brandColor : theme.dividerColor,
              width: _isOpen ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.itemLabel(widget.value),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: theme.brightness == Brightness.dark ? Colors.white : Colors.black,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AnimatedRotation(
                turns: _isOpen ? 0.5 : 0.0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                child: Icon(Icons.keyboard_arrow_down, size: 20, color: theme.brightness == Brightness.dark ? Colors.white : Colors.black),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
