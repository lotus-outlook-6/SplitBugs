import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

class EditProfileScreen extends StatefulWidget {
  final VoidCallback? onClose;
  const EditProfileScreen({super.key, this.onClose});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  
  String _initialFirstName = '';
  String _initialDob = '';
  String _phonePrefix = '+91';

  String _pfpBase64 = '';
  String _themeColor = '';
  String _initialPfpBase64 = '';
  String _initialThemeColor = '';

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final name = StorageService.getString('user_name') ?? '';
    final email = StorageService.getString('user_email') ?? '';
    final dob = StorageService.getString('user_dob') ?? '';
    final phone = StorageService.getString('user_phone') ?? '';

    String prefix = '+91';
    String number = phone;
    if (phone.contains(' ')) {
      final parts = phone.split(' ');
      prefix = parts[0];
      number = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    }

    final pfpBase64 = StorageService.getString('user_pfp_base64') ?? '';
    final themeColor = StorageService.getString('user_pfp_color') ?? '';

    if (mounted) {
      setState(() {
        _firstNameController.text = name;
        _emailController.text = email;
        _dobController.text = dob;
        _contactController.text = number;
        _phonePrefix = prefix;
        _initialFirstName = name;
        _initialDob = dob;
        _pfpBase64 = pfpBase64;
        _themeColor = themeColor;
        _initialPfpBase64 = pfpBase64;
        _initialThemeColor = themeColor;
      });
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final today = DateTime.now();
    
    DateTime initial = today;
    if (_dobController.text.isNotEmpty) {
      try {
        final parts = _dobController.text.split('/');
        initial = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        if (initial.isAfter(today)) initial = today;
        if (initial.isBefore(DateTime(1900))) initial = DateTime(1900);
      } catch (_) {}
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: today,
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: AppTheme.brandColor,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final formatted = "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      setState(() {
        _dobController.text = formatted;
      });
    }
  }

  bool _isAgeValid(String dobStr) {
    if (dobStr.isEmpty) return false;
    try {
      final parts = dobStr.split('/');
      if (parts.length != 3) return false;
      final day = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final year = int.parse(parts[2]);
      
      final dob = DateTime(year, month, day);
      final today = DateTime.now();
      
      var age = today.year - dob.year;
      if (today.month < dob.month || (today.month == dob.month && today.day < dob.day)) {
        age--;
      }
      return age >= 12;
    } catch (e) {
      return false;
    }
  }



  Future<void> _pickImage() async {
    final theme = Theme.of(context);
    final scaffoldBg = theme.scaffoldBackgroundColor;
    final onSurface = theme.colorScheme.onSurface;

    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    Uint8List bytes;
    if (!kIsWeb) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: image.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Photo',
            toolbarColor: scaffoldBg,
            toolbarWidgetColor: onSurface,
            activeControlsWidgetColor: AppTheme.brandColor,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Crop Profile Photo',
            aspectRatioLockEnabled: true,
          ),
        ],
      );
      if (croppedFile == null) return;
      bytes = await croppedFile.readAsBytes();
    } else {
      bytes = await image.readAsBytes();
    }

    if (bytes.lengthInBytes > 3 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image size must be less than 3MB'), backgroundColor: Colors.red),
        );
      }
      return;
    }

    final base64String = base64Encode(bytes);
    if (mounted) {
      setState(() {
        _pfpBase64 = base64String;
        _themeColor = '';
      });
    }
  }

  void _cycleThemeColor() {
    final List<Color> vibrantColors = [
      Colors.pink, Colors.purple, Colors.deepPurple, Colors.indigo,
      Colors.blue, Colors.lightBlue, Colors.cyan, Colors.teal,
      Colors.green, Colors.lightGreen, Colors.orange, Colors.deepOrange,
    ];
    final random = Random();
    final nextColor = vibrantColors[random.nextInt(vibrantColors.length)];
    setState(() {
      _themeColor = nextColor.value.toString();
      _pfpBase64 = '';
    });
  }

  Widget _buildLabelRow(String label, {bool isLocked = false}) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: theme.colorScheme.onSurface),
          ),
          if (isLocked)
            Row(
              children: [
                Icon(Icons.lock_outline, size: 14, color: secondaryText),
                const SizedBox(width: 4),
                Text(
                  'Locked',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondaryText),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    Widget? prefix,
    Widget? suffix,
    bool readOnly = false,
    VoidCallback? onTap,
    Color? fillColor,
    String? hintText,
  }) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;
    final effectiveFillColor = fillColor ?? theme.colorScheme.surface;

    return Container(
      decoration: BoxDecoration(
        color: effectiveFillColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: IgnorePointer(
          ignoring: readOnly && onTap == null,
          child: TextField(
            controller: controller,
            readOnly: readOnly,
            onTap: onTap,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: readOnly && onTap == null ? secondaryText : theme.colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              prefixIcon: prefix,
              suffixIcon: suffix,
              hintText: hintText,
              hintStyle: TextStyle(color: secondaryText.withValues(alpha: 0.6), fontSize: 15, fontWeight: FontWeight.w400),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: readOnly ? theme.dividerColor : AppTheme.brandColor, width: readOnly ? 1 : 1.5),
              ),
              filled: true,
              fillColor: effectiveFillColor,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;
    final lockedFieldBg = theme.dividerColor.withValues(alpha: 0.12);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        titleSpacing: 24,
        title: Row(
          children: [
            Container(
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: theme.dividerColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface, size: 24),
                onPressed: () {
                  context.pop();
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Edit Profile',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: theme.dividerColor,
            height: 1.0,
          ),
        ),
      ),
      body: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Profile Picture
          UserAvatar(
            radius: 48,
            name: _firstNameController.text.isNotEmpty ? _firstNameController.text : _initialFirstName,
            base64Image: _pfpBase64,
            themeColorHex: _themeColor,
            showCameraIcon: true,
            cameraMenuEntries: [
              PopupMenuItem(
                value: 1,
                child: Row(
                  children: [
                    Icon(Icons.upload_outlined, color: theme.colorScheme.onSurface, size: 20),
                    const SizedBox(width: 12),
                    Text('Upload Photo', style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 15)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 2,
                child: Row(
                  children: [
                    Icon(Icons.sync, color: theme.colorScheme.onSurface, size: 20),
                    const SizedBox(width: 12),
                    Text('Change Theme Color', style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 15)),
                  ],
                ),
              ),
            ],
            onCameraMenuSelected: (value) {
              if (value == 1) _pickImage();
              if (value == 2) _cycleThemeColor();
            },
          ),
          const SizedBox(height: 12),
          Text(
            'JPEG and PNG only, max 3MB.',
            style: TextStyle(color: secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 32),

          // Form Fields
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabelRow('First Name'),
              _buildTextField(controller: _firstNameController),
              const SizedBox(height: 20),

              _buildLabelRow('Email address', isLocked: true),
              _buildTextField(
                controller: _emailController,
                readOnly: true,
                fillColor: lockedFieldBg,
              ),
              const SizedBox(height: 20),

              _buildLabelRow('Date of Birth'),
              _buildTextField(
                controller: _dobController,
                readOnly: true,
                onTap: () => _selectDate(context),
                hintText: 'dd/mm/yyyy',
                suffix: Icon(Icons.calendar_today_outlined, color: secondaryText, size: 20),
              ),
              const SizedBox(height: 20),

              _buildLabelRow('Contact Number', isLocked: true),
              _buildTextField(
                controller: _contactController,
                readOnly: true,
                fillColor: lockedFieldBg,
                hintText: 'XXXXXXXXXX',
                prefix: IntrinsicHeight(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 16),
                      Text(_phonePrefix, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: secondaryText)),
                      const SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down, size: 16, color: secondaryText),
                      const SizedBox(width: 12),
                      VerticalDivider(color: theme.dividerColor, width: 1, indent: 12, endIndent: 12),
                      const SizedBox(width: 12),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // Save Changes Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (!_isAgeValid(_dobController.text)) {
                      final messenger = ScaffoldMessenger.of(context);
                      messenger.hideCurrentSnackBar();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('You must be at least 12 years old'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    final hasChanges = _firstNameController.text != _initialFirstName || 
                                       _dobController.text != _initialDob ||
                                       _pfpBase64 != _initialPfpBase64 ||
                                       _themeColor != _initialThemeColor;
                    
                    if (hasChanges) {
                      StorageService.setString('user_name', _firstNameController.text);
                      StorageService.setString('user_dob', _dobController.text);
                      StorageService.setString('user_pfp_base64', _pfpBase64);
                      StorageService.setString('user_pfp_color', _themeColor);
                    }
                    
                    final messenger = ScaffoldMessenger.of(context);
                    messenger.hideCurrentSnackBar();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(hasChanges ? 'Profile updated successfully' : 'No changes to save'),
                        duration: const Duration(seconds: 2),
                        backgroundColor: hasChanges ? AppTheme.successColor : Colors.grey[800],
                      ),
                      ).closed.then((_) {
                      if (hasChanges && mounted) {
                        context.pop();
                      }
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1), // Matching the indigo button in image
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  child: const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ],
      ),
      ),
    );
  }
}
