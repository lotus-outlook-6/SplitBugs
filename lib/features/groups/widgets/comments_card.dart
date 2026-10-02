import 'dart:ui';
import 'package:flutter/material.dart';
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

class _CommentsCardState extends State<CommentsCard> {
  final _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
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
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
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
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(32),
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
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                  },
                ),
                child: ListView.builder(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.zero,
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

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UserAvatar(
                            radius: 16,
                            name: displayName,
                            base64Image: avatarBase64,
                            themeColorHex: avatarColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      displayName,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    Text(
                                      DateFormat('MMM dd, hh:mm a').format(comment.timestamp),
                                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  comment.text,
                                  style: const TextStyle(fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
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
