import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';

class UserAvatar extends StatelessWidget {
  static final Map<String, Uint8List> _bytesCache = {};

  final double radius;
  final String? name;
  final String? base64Image;
  final String? themeColorHex;
  final VoidCallback? onTapCamera;
  final bool showCameraIcon;
  final List<PopupMenuEntry<int>>? cameraMenuEntries;
  final ValueChanged<int>? onCameraMenuSelected;

  const UserAvatar({
    super.key,
    required this.radius,
    this.name,
    this.base64Image,
    this.themeColorHex,
    this.onTapCamera,
    this.showCameraIcon = false,
    this.cameraMenuEntries,
    this.onCameraMenuSelected,
  });

  String _getInitials(String name) {
    final cleanName = name.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim();
    if (cleanName.isEmpty) return '';
    List<String> names = cleanName.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (names.isEmpty) return '';
    if (names.length == 1) {
      return names[0].substring(0, 1).toUpperCase();
    }
    return '${names.first.substring(0, 1).toUpperCase()}${names.last.substring(0, 1).toUpperCase()}';
  }

  Color? _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    try {
      return Color(int.parse(hex));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget avatarContent;

    if (base64Image != null && base64Image!.isNotEmpty) {
      try {
        final bytes = _bytesCache.putIfAbsent(base64Image!, () => base64Decode(base64Image!));
        avatarContent = ClipOval(
          child: Image.memory(
            bytes,
            width: radius * 2,
            height: radius * 2,
            fit: BoxFit.cover,
          ),
        );
      } catch (e) {
        avatarContent = _buildFallbackAvatar();
      }
    } else {
      final color = _parseColor(themeColorHex) ??
          (name != null && name!.trim().isNotEmpty ? ColorUtils.getColorForString(name!) : null);
      final initials = name != null ? _getInitials(name!) : '';

      if (color != null && initials.isNotEmpty) {
        avatarContent = CircleAvatar(
          radius: radius,
          backgroundColor: color,
          child: Text(
            initials,
            style: TextStyle(
              color: Colors.white,
              fontSize: radius * 0.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      } else {
        avatarContent = _buildFallbackAvatar();
      }
    }

    if (!showCameraIcon) {
      return avatarContent;
    }

    final theme = Theme.of(context);
    Widget cameraIconContainer = Container(
      width: radius * 0.7,
      height: radius * 0.7,
      decoration: BoxDecoration(
        color: theme.cardColor,
        shape: BoxShape.circle,
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.camera_alt_outlined,
        size: radius * 0.35,
        color: theme.colorScheme.onSurface,
      ),
    );

    return Stack(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: cameraMenuEntries == null ? onTapCamera : null,
          child: MouseRegion(
            cursor: (cameraMenuEntries == null && onTapCamera != null)
                ? SystemMouseCursors.click
                : MouseCursor.defer,
            child: avatarContent,
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTapDown: (details) {
                if (cameraMenuEntries != null) {
                  final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
                  showMenu<int>(
                    context: context,
                    items: cameraMenuEntries!,
                    position: RelativeRect.fromRect(
                      details.globalPosition & Size.zero,
                      Offset.zero & overlay.size,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: theme.dividerColor),
                    ),
                    color: theme.cardColor,
                    surfaceTintColor: Colors.transparent,
                    elevation: 4,
                  ).then((value) {
                    if (value != null && onCameraMenuSelected != null) {
                      onCameraMenuSelected!(value);
                    }
                  });
                } else if (onTapCamera != null) {
                  onTapCamera!();
                }
              },
              child: cameraIconContainer,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackAvatar() {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        color: AppTheme.brandColor.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(
          Icons.person,
          size: radius,
          color: AppTheme.brandColor,
        ),
      ),
    );
  }
}
