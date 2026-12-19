import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/groups/models/comment_entry.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:intl/intl.dart';

class CommentsCard extends StatefulWidget {
  final GroupModel group;
  final Color groupColor;
  final ScrollController? parentScrollController;
  final bool initiallyExpanded;

  const CommentsCard({
    super.key, 
    required this.group, 
    required this.groupColor,
    this.parentScrollController,
    this.initiallyExpanded = false,
  });

  @override
  State<CommentsCard> createState() => CommentsCardState();
}

class CommentsCardState extends State<CommentsCard> with SingleTickerProviderStateMixin {
  final _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isHovered = false;
  bool _isExpanded = false;

  late final AnimationController _animationController;
  late final Animation<double> _expandAnimation;

  double? _scrollStartPixels;
  double? _scrollTargetPixels;

  bool get isExpanded => _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: widget.initiallyExpanded ? 1.0 : 0.0,
    );
    _expandAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _animationController.addListener(() {
      if (_scrollStartPixels != null && _scrollTargetPixels != null && widget.parentScrollController?.hasClients == true) {
        // Wait for layout so maxScrollExtent reflects the new SizeTransition height
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || widget.parentScrollController?.hasClients != true) return;
          final currentTarget = _scrollStartPixels! + (_scrollTargetPixels! - _scrollStartPixels!) * _expandAnimation.value;
          final clampTarget = currentTarget.clamp(0.0, widget.parentScrollController!.position.maxScrollExtent);
          widget.parentScrollController!.position.jumpTo(clampTarget);
        });
      }
    });
  }

  void expandComments() {
    if (!_isExpanded) {
      setState(() {
        _isExpanded = true;
      });
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0.0);
      }
      _scrollToEnsureVisible();
      _animationController.forward();
    }
  }

  void closeComments() {
    if (_isExpanded) {
      setState(() {
        _isExpanded = false;
        _animationController.reverse();
      });
    }
  }

  @override
  void didUpdateWidget(covariant CommentsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.group.comments.length != oldWidget.group.comments.length) {
      if (_isExpanded) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              0.0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEnsureVisible() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || widget.parentScrollController?.hasClients != true) return;

    final position = renderBox.localToGlobal(Offset.zero).dy;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Estimate the expanded height (Comments header + list + input + padding)
    final estimatedExpandedHeight = 360.0;
    final bottomPosition = position + estimatedExpandedHeight;
    final minSafeTop = 130.0; // Header height + padding
    
    _scrollStartPixels = null;
    _scrollTargetPixels = null;
    
    if (position < minSafeTop) {
      final scrollAmount = position - minSafeTop;
      _scrollStartPixels = widget.parentScrollController!.position.pixels;
      _scrollTargetPixels = _scrollStartPixels! + scrollAmount;
    } else if (bottomPosition > screenHeight - 20) {
      double scrollAmount = bottomPosition - (screenHeight - 20);
      if (position - scrollAmount < minSafeTop) {
        scrollAmount = position - minSafeTop;
      }
      if (scrollAmount > 0) {
        _scrollStartPixels = widget.parentScrollController!.position.pixels;
        _scrollTargetPixels = _scrollStartPixels! + scrollAmount;
      }
    }
  }

  void _toggleExpanded() {
    FeedbackService.selectionClick();
    setState(() {
      _isExpanded = !_isExpanded;
    });
    if (_isExpanded) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0.0);
      }
      _scrollToEnsureVisible();
      _animationController.forward();
    } else {
      _scrollStartPixels = null;
      _scrollTargetPixels = null;
      _animationController.reverse();
    }
  }

  void _postComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) {
      FeedbackService.selectionClick();
      return;
    }
    FeedbackService.mediumImpact();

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
    final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
    groupsProvider.addComment(widget.group.id, comment, activityProvider);

    _commentController.clear();
    FocusScope.of(context).unfocus();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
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

    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: theme.brightness == Brightness.dark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: _toggleExpanded,
            borderRadius: _isExpanded 
                ? const BorderRadius.vertical(top: Radius.circular(20)) 
                : BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Comments',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: theme.textTheme.bodySmall?.color ?? Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
          SizeTransition(
            sizeFactor: _expandAnimation,
            axisAlignment: -1.0,
            child: Column(
                    children: [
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
                          onExit: (_) => setState(() => _isHovered = false),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 160), // Roughly 2 messages
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                // Always absorb — scroll inside comments never
                                // leaks to the parent page.
                                return true;
                              },
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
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
                                      physics: const ClampingScrollPhysics(),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      reverse: true,
                                      itemCount: widget.group.comments.length,
                                      itemBuilder: (context, index) {
                                        // Since list is reversed, we need to map index 0 to the last item
                                        final comment = widget.group.comments[widget.group.comments.length - 1 - index];
                                        final cleanAuthor = comment.authorName
                                            .replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '')
                                            .trim();
                                        final isMe = cleanAuthor.toLowerCase() == 'me' ||
                                            comment.authorName.contains('(You)') ||
                                            (cleanMyName.isNotEmpty &&
                                                cleanAuthor.toLowerCase() == cleanMyName.toLowerCase());

                                        final avatarBase64 = isMe
                                            ? ((myBase64 != null && myBase64.isNotEmpty)
                                                ? myBase64
                                                : null)
                                            : comment.avatarBase64;
                                        final avatarColor = isMe
                                            ? ((myColor != null && myColor.isNotEmpty)
                                                ? myColor
                                                : null)
                                            : comment.avatarColor;
                                        final displayName = isMe
                                            ? (cleanMyName.isNotEmpty ? cleanMyName : cleanAuthor)
                                            : comment.authorName;

                                        final timeStr = DateFormat('hh:mm a')
                                            .format(comment.timestamp)
                                            .toLowerCase();

                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                          child: isMe
                                              ? Column(
                                                  crossAxisAlignment: CrossAxisAlignment.end,
                                                  children: [
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(right: 44, bottom: 4),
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
                                                            padding: const EdgeInsets.symmetric(
                                                                horizontal: 18, vertical: 12),
                                                            decoration: BoxDecoration(
                                                              color: const Color(0xFF5B67EA),
                                                              borderRadius:
                                                                  BorderRadius.circular(20),
                                                              boxShadow: [
                                                                BoxShadow(
                                                                  color: const Color(0xFF5B67EA)
                                                                      .withValues(alpha: 0.25),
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
                                                      padding:
                                                          const EdgeInsets.only(left: 44, bottom: 4),
                                                      child: Text(
                                                        '$displayName   $timeStr',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w500,
                                                          color: theme.textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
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
                                                            padding: const EdgeInsets.symmetric(
                                                                horizontal: 18, vertical: 12),
                                                            decoration: BoxDecoration(
                                                              color: theme.brightness == Brightness.dark
                                                                  ? theme.colorScheme.surface
                                                                  : theme.scaffoldBackgroundColor,
                                                              borderRadius:
                                                                  BorderRadius.circular(20),
                                                              border: Border.all(color: theme.dividerColor),
                                                            ),
                                                            child: Text(
                                                              comment.text,
                                                              style: TextStyle(
                                                                color: theme.colorScheme.onSurface,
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
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: theme.dividerColor),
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
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _commentController,
                                  keyboardType: TextInputType.text,
                                  textCapitalization: TextCapitalization.sentences,
                                  textInputAction: TextInputAction.send,
                                  style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 15),
                                  decoration: InputDecoration(
                                    hintText: 'Add a comment...',
                                    hintStyle: TextStyle(color: theme.textTheme.bodySmall?.color ?? Colors.grey.shade400, fontSize: 15),
                                    filled: false,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                  ),
                                  onSubmitted: (_) => _postComment(),
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: widget.groupColor,
                                  shape: BoxShape.circle,
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _postComment,
                                    customBorder: const CircleBorder(),
                                    child: const Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Icon(
                                        Icons.send_rounded,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
      ),
    );
  }
}
