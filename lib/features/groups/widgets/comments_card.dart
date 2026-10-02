import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/groups/models/comment_entry.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:intl/intl.dart';

class CommentsCard extends StatefulWidget {
  final GroupModel group;
  final Color groupColor;

  const CommentsCard({Key? key, required this.group, required this.groupColor}) : super(key: key);

  @override
  State<CommentsCard> createState() => _CommentsCardState();
}

class _CommentsCardState extends State<CommentsCard> with SingleTickerProviderStateMixin {
  final _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isHovered = false;
  double? _targetOffset;
  ScrollPosition? _parentScrollPosition;
  DateTime? _lastParentScrollTime;

  late AnimationController _springController;
  double _rawOverscroll = 0.0;
  double _overscroll = 0.0;
  Timer? _springBackTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newParentPosition = Scrollable.maybeOf(context)?.position;
    if (newParentPosition != _parentScrollPosition) {
      _parentScrollPosition?.removeListener(_onParentScrolled);
      _parentScrollPosition = newParentPosition;
      _parentScrollPosition?.addListener(_onParentScrolled);
    }
  }

  void _onParentScrolled() {
    _lastParentScrollTime = DateTime.now();
  }

  @override
  void initState() {
    super.initState();
    _springController = AnimationController.unbounded(vsync: this);
    _springController.addListener(() {
      setState(() {
        _overscroll = _springController.value;
      });
    });
    _springController.addStatusListener((status) {
      if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
        if (_overscroll != 0.0) {
          setState(() {
            _overscroll = 0.0;
            _rawOverscroll = 0.0;
          });
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void didUpdateWidget(covariant CommentsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.group.comments.length != oldWidget.group.comments.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _parentScrollPosition?.removeListener(_onParentScrolled);
    _springBackTimer?.cancel();
    _springController.dispose();
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _applyOverscroll(double deltaY) {
    _springBackTimer?.cancel();
    _springController.stop();

    // deltaY is negative when user scrolls wheel UP -> pull downward (positive displacement)
    // deltaY is positive when user scrolls wheel DOWN -> pull upward (negative displacement)
    _rawOverscroll += -deltaY * 0.45;

    // Apple/Chromium rubber band damping formula:
    // f(x) = (x * dimension * c) / (dimension + c * |x|)
    const double dimension = 168.0;
    const double c = 0.55;
    final absRaw = _rawOverscroll.abs();
    final damped = (absRaw * dimension * c) / (dimension + c * absRaw);
    final clamped = damped.clamp(0.0, 32.0);

    setState(() {
      _overscroll = _rawOverscroll >= 0 ? clamped : -clamped;
    });

    // Immediate release with 15ms debounce so spring fires as soon as scrolling stops
    _springBackTimer = Timer(const Duration(milliseconds: 15), () => _springBack(0.0));
  }

  void _springBack([double initialVelocity = 0.0]) {
    if (!mounted || _overscroll == 0.0) return;
    _rawOverscroll = 0.0;

    // Fast, ultra-responsive critically damped spring simulation
    final simulation = SpringSimulation(
      const SpringDescription(
        mass: 1.0,
        stiffness: 750.0,
        damping: 48.0,
      ),
      _overscroll,
      0.0,
      initialVelocity,
    );

    _springController.animateWith(simulation);
  }

  void _onPointerSignal(PointerSignalEvent pointerSignal) {
    if (pointerSignal is! PointerScrollEvent) return;

    // 1. If the website is actively scrolling (within 250ms), user is scrolling the webpage past this card.
    // Do NOT capture; allow the website scroll to proceed smoothly without any hitch or lag.
    final now = DateTime.now();
    final isPageActivelyScrolling = _lastParentScrollTime != null &&
        now.difference(_lastParentScrollTime!).inMilliseconds < 250;

    if (!_isHovered || isPageActivelyScrolling) {
      return;
    }

    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (!pos.hasContentDimensions) return;
    if (pos.maxScrollExtent <= pos.minScrollExtent) return;

    final currentOffset = _targetOffset ?? _scrollController.offset;
    final deltaY = pointerSignal.scrollDelta.dy;

    // 2. User is intentionally scrolling inside the comment box!
    // As requested: "when we are intentionally scrolling inside the comment box then the scroll shoulnt effect on the site it should have a stretch arc that apprears in android when we scroll to to very end of a site or you can implement the latest android rubber pull effect that is used in latest android versions"
    // Always register so the outer website NEVER scrolls while interacting inside the comment box:
    GestureBinding.instance.pointerSignalResolver.register(pointerSignal, (event) {
      final isAtTop = currentOffset <= pos.minScrollExtent + 1.0;
      final isAtBottom = currentOffset >= pos.maxScrollExtent - 1.0;

      if (deltaY < 0 && isAtTop) {
        // Scrolled UP past the top -> Android rubber stretch & arc pull effect!
        _applyOverscroll(deltaY);
        return;
      }

      if (deltaY > 0 && isAtBottom) {
        // Scrolled DOWN past the bottom -> Android rubber stretch & arc pull effect!
        _applyOverscroll(deltaY);
        return;
      }

      // Normal internal smooth scroll
      final step = deltaY.clamp(-80.0, 80.0);
      final newTarget = (currentOffset + step).clamp(
        pos.minScrollExtent,
        pos.maxScrollExtent,
      );
      _targetOffset = newTarget;

      _scrollController.animateTo(
        newTarget,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      ).then((_) {
        if (_targetOffset == newTarget) {
          _targetOffset = null;
        }
      });
    });
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (!pos.hasContentDimensions) return;

    final dy = details.primaryDelta ?? 0.0;
    final isAtTop = _scrollController.offset <= pos.minScrollExtent;
    final isAtBottom = _scrollController.offset >= pos.maxScrollExtent;

    if (dy > 0 && isAtTop) {
      _applyOverscroll(-dy * 1.5);
      return;
    } else if (dy < 0 && isAtBottom) {
      _applyOverscroll(-dy * 1.5);
      return;
    }

    final newOffset = (_scrollController.offset - dy).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    _scrollController.jumpTo(newOffset);
    _targetOffset = newOffset;
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    _springBack();
  }

  void _postComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final myName = StorageService.getString('user_name') ?? 'Me';
    final cleanMyName = myName.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim();
    final pfpBase64 = StorageService.getString('user_pfp_base64');
    final pfpColor = StorageService.getString('user_pfp_color');
    
    final comment = CommentEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      authorName: cleanMyName.isNotEmpty ? cleanMyName : 'Me',
      text: text,
      timestamp: DateTime.now(),
      avatarBase64: (pfpBase64 != null && pfpBase64.isNotEmpty) ? pfpBase64 : null,
      avatarColor: (pfpColor != null && pfpColor.isNotEmpty) ? pfpColor : null,
    );

    final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
    groupsProvider.addComment(widget.group.id, comment);
    
    _commentController.clear();
    FocusScope.of(context).unfocus();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final myName = StorageService.getString('user_name') ?? 'Me';
    final cleanMyName = myName.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim();
    final myBase64 = StorageService.getString('user_pfp_base64');
    final myColor = StorageService.getString('user_pfp_color');

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'Comments',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          
          if (widget.group.comments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No comments yet. Start the conversation!',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 15,
                  ),
                ),
              ),
            )
          else
            MouseRegion(
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() {
                _isHovered = false;
                _targetOffset = null;
                _springBack();
              }),
              child: Listener(
                onPointerSignal: _onPointerSignal,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragUpdate: _onVerticalDragUpdate,
                  onVerticalDragEnd: _onVerticalDragEnd,
                  onVerticalDragCancel: () => _springBack(0.0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 168),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Transform.translate(
                        offset: Offset(0, _overscroll),
                        child: RawScrollbar(
                          controller: _scrollController,
                          thumbVisibility: _isHovered,
                          thickness: 3,
                          radius: const Radius.circular(3),
                          thumbColor: const Color(0xFF5B67EA).withValues(alpha: 0.4),
                          child: ScrollConfiguration(
                            behavior: ScrollConfiguration.of(context).copyWith(
                              scrollbars: false,
                            ),
                            child: ListView.builder(
                              controller: _scrollController,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              itemCount: widget.group.comments.length,
                              itemBuilder: (context, index) {
                    final comment = widget.group.comments[index];
                    final cleanAuthor = comment.authorName.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim();
                    final isMe = cleanAuthor.toLowerCase() == 'me' ||
                        comment.authorName.contains('(You)') ||
                        (cleanMyName.isNotEmpty && cleanAuthor.toLowerCase() == cleanMyName.toLowerCase());

                    final avatarBase64 = isMe
                        ? ((myBase64 != null && myBase64.isNotEmpty) ? myBase64 : null)
                        : comment.avatarBase64;
                    final avatarColor = isMe
                        ? ((myColor != null && myColor.isNotEmpty) ? myColor : null)
                        : comment.avatarColor;
                    final displayName = isMe
                        ? (cleanMyName.isNotEmpty ? cleanMyName : cleanAuthor)
                        : comment.authorName;

                    final timeStr = DateFormat('hh:mm a').format(comment.timestamp).toLowerCase();

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: isMe
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 44, bottom: 4),
                                  child: Text(
                                    '$timeStr   You',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Flexible(
                                      child: Container(
                                        margin: const EdgeInsets.only(left: 48),
                                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF5B67EA), // Vibrant purple bubble from Image 2
                                          borderRadius: BorderRadius.circular(20),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF5B67EA).withValues(alpha: 0.25),
                                              blurRadius: 8,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          comment.text,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    UserAvatar(
                                      radius: 16,
                                      name: displayName,
                                      base64Image: avatarBase64,
                                      themeColorHex: avatarColor,
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(left: 44, bottom: 4),
                                  child: Text(
                                    '$displayName   $timeStr',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    UserAvatar(
                                      radius: 16,
                                      name: displayName,
                                      base64Image: avatarBase64,
                                      themeColorHex: avatarColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Container(
                                        margin: const EdgeInsets.only(right: 48),
                                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3F4F6),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          comment.text,
                                          style: const TextStyle(
                                            color: Color(0xFF1F2937),
                                            fontSize: 15,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
),
          
          Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  UserAvatar(
                    radius: 16,
                    name: cleanMyName.isNotEmpty ? cleanMyName : 'Me',
                    base64Image: myBase64,
                    themeColorHex: myColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                      onSubmitted: (_) => _postComment(),
                    ),
                  ),
                  GestureDetector(
                    onTap: _postComment,
                    child: Container(
                      margin: const EdgeInsets.all(4),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: widget.groupColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
