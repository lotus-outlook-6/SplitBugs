import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/widgets/photo_crop_screen.dart';

/// Modal bottom sheet offering Camera, Gallery, Change color theme, and optional removal.
class PhotoOptionsBottomSheet extends StatelessWidget {
  final String title;
  final bool canRemove;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onChangeColor;
  final VoidCallback? onRemove;

  const PhotoOptionsBottomSheet({
    super.key,
    required this.title,
    required this.canRemove,
    required this.onCamera,
    required this.onGallery,
    required this.onChangeColor,
    this.onRemove,
  });

  /// Shows the themed photo options modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String title,
    required bool canRemove,
    required VoidCallback onCamera,
    required VoidCallback onGallery,
    required VoidCallback onChangeColor,
    VoidCallback? onRemove,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => PhotoOptionsBottomSheet(
        title: title,
        canRemove: canRemove,
        onCamera: onCamera,
        onGallery: onGallery,
        onChangeColor: onChangeColor,
        onRemove: onRemove,
      ),
    );
  }

  /// Picks an image from [source], validates format, opens the square crop editor,
  /// enforces `< 3MB`, and returns base64.
  static Future<String?> pickAndCropBase64Image(
    BuildContext context, {
    required ImageSource source,
    required String cropTitle,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final picker = ImagePicker();
      AppLockService.beginExternalFlow();
      final XFile? image;
      try {
        image = await picker.pickImage(source: source);
      } finally {
        Future.delayed(const Duration(milliseconds: 300), () {
          AppLockService.endExternalFlow();
        });
      }
      if (image == null) return null;

      final rawBytes = await image.readAsBytes();

      // Validate that the current platform codec can decode the image (e.g. HEIC on web).
      try {
        final codec = await ui.instantiateImageCodec(rawBytes);
        codec.dispose();
      } catch (_) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Unsupported image format (e.g. HEIC on web). Please use JPEG or PNG.'),
            backgroundColor: Colors.red,
          ),
        );
        return null;
      }

      if (!context.mounted) return null;
      final croppedBytes = await PhotoCropScreen.open(
        context,
        imageBytes: rawBytes,
        title: cropTitle,
      );
      if (croppedBytes == null) return null;

      if (croppedBytes.lengthInBytes > 3 * 1024 * 1024) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Image size must be less than 3MB'),
            backgroundColor: Colors.red,
          ),
        );
        return null;
      }

      return base64Encode(croppedBytes);
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? 'Camera is not available on this device'
                : 'Unable to load selected photo',
          ),
        ),
      );
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final muted = theme.textTheme.bodySmall?.color ?? Colors.grey.shade500;

    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.close, color: onSurface, size: 22),
                    onPressed: () {
                      FeedbackService.lightImpact();
                      Navigator.of(context).pop();
                    },
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (canRemove && onRemove != null)
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: onSurface, size: 22),
                      onPressed: () {
                        FeedbackService.heavyImpact();
                        Navigator.of(context).pop();
                        onRemove!();
                      },
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
            const SizedBox(height: 6),
            _OptionTile(
              icon: Icons.photo_camera_outlined,
              label: 'Camera',
              iconColor: muted,
              textColor: onSurface,
              onTap: () {
                Navigator.of(context).pop();
                onCamera();
              },
            ),
            _OptionTile(
              icon: Icons.photo_outlined,
              label: 'Gallery',
              iconColor: muted,
              textColor: onSurface,
              onTap: () {
                Navigator.of(context).pop();
                onGallery();
              },
            ),
            _OptionTile(
              icon: Icons.palette_outlined,
              label: 'Change color theme',
              iconColor: muted,
              textColor: onSurface,
              onTap: () {
                Navigator.of(context).pop();
                onChangeColor();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color textColor;
  final VoidCallback onTap;

  const _OptionTile({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          FeedbackService.lightImpact();
          onTap();
        },
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: 20),
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
