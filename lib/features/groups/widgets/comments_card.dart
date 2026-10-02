import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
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
  final ScrollController? parentScrollController;

  const CommentsCard({
    super.key, 
    required this.group, 
    required this.groupColor,
    this.parentScrollController,
  });

  @override
  State<CommentsCard> createState() => CommentsCardState();
}

class CommentsCardState extends State<CommentsCard> {
  final _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isHovered = false;
  bool _isExpanded = false;
  double _dragAmount = 0.0;

  bool get isExpanded => _isExpanded;

  @override
  void initState() {
    super.initState();
  }

  void closeComments() {
    if (_isExpanded) {
      setState(() {
        _isExpanded = false;
        _dragAmount = 0.0;
      });
    }
  }

  void addDragAmount(double delta) {
    if (_isExpanded) return;
    setState(() {
      _dragAmount += delta;
      if (_dragAmount > 60) {
        _isExpanded = true;
        _dragAmount = 0.0;
        _scrollToBottom();
      }
    });
  }

  void onDragEnd() {
    if (!_isExpanded && _dragAmount > 0) {
      setState(() {
        if (_dragAmount > 30) {
          _isExpanded = true;
          _scrollToBottom();
        }
        _dragAmount = 0.0;
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.parentScrollController?.hasClients == true) {
        widget.parentScrollController!.animateTo(
          widget.parentScrollController!.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant CommentsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.group.comments.length != oldWidget.group.comments.length) {
      if (_isExpanded) {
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
  }

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
      _dragAmount = 0.0;
    });
    if (_isExpanded) {
      _scrollToBottom();
    }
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
        border: Border.all(
          color: const Color(0xFFE5E7EB),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: _toggleExpanded,
            behavior: HitTestBehavior.opaque,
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
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: _isExpanded
                ? Column(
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
                                if (notification is ScrollUpdateNotification) {
                                  if (notification.scrollDelta != null && 
                                      notification.scrollDelta! < 0 && 
                                      notification.metrics.pixels <= notification.metrics.minScrollExtent) {
                                    setState(() => _isExpanded = false);
                                  }
                                }
                                if (notification is OverscrollNotification && notification.overscroll < 0) {
                                  setState(() => _isExpanded = false);
                                }
                                return false;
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
                                      physics: const BouncingScrollPhysics(),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      itemCount: widget.group.comments.length,
                                      itemBuilder: (context, index) {
                                        final comment = widget.group.comments[index];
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
                                                            padding: const EdgeInsets.symmetric(
                                                                horizontal: 18, vertical: 12),
                                                            decoration: BoxDecoration(
                                                              color: const Color(0xFFF3F4F6),
                                                              borderRadius:
                                                                  BorderRadius.circular(20),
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
                  )
                : (_dragAmount > 0 
                    ? SizedBox(width: double.infinity, height: _dragAmount.clamp(0.0, 300.0))
                    : const SizedBox(width: double.infinity, height: 0)),
          ),
        ],
      ),
    );
  }
}
