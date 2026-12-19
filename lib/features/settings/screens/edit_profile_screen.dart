import 'package:flutter/material.dart';
import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'package:splitsbug_app/core/widgets/photo_options_bottom_sheet.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/services/android_toast_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';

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
    var themeColor = StorageService.getString('user_pfp_color') ?? '';
    if (themeColor.isEmpty && name.isNotEmpty) {
      themeColor = UserAccountService.defaultPfpColorForName(name);
      await StorageService.setString('user_pfp_color', themeColor);
      await UserAccountService.syncActiveUserProfile();
    }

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
    FeedbackService.lightImpact();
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
      FeedbackService.selectionClick();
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



  Future<void> _pickImage(ImageSource source) async {
    final base64String = await PhotoOptionsBottomSheet.pickAndCropBase64Image(
      context,
      source: source,
      cropTitle: 'Crop Profile Photo',
    );
    if (base64String != null && mounted) {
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
    var nextColor = vibrantColors[random.nextInt(vibrantColors.length)];
    if (vibrantColors.length > 1 && nextColor.toARGB32().toString() == _themeColor) {
      nextColor = vibrantColors[(vibrantColors.indexOf(nextColor) + 1) % vibrantColors.length];
    }
    setState(() {
      _themeColor = nextColor.toARGB32().toString();
      _pfpBase64 = '';
    });
  }

  void _showProfilePhotoOptions() {
    FeedbackService.lightImpact();
    PhotoOptionsBottomSheet.show(
      context,
      title: 'Profile picture',
      canRemove: _pfpBase64.isNotEmpty,
      onCamera: () => _pickImage(ImageSource.camera),
      onGallery: () => _pickImage(ImageSource.gallery),
      onChangeColor: _cycleThemeColor,
      onRemove: () {
        setState(() {
          _pfpBase64 = '';
        });
      },
    );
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
          ignoring: readOnly,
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
                  FeedbackService.lightImpact();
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
            onTapCamera: _showProfilePhotoOptions,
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
                onTap: () {
                  FeedbackService.lightImpact();
                  AndroidToastService.show(
                    context,
                    'Contact developer for email migration or update queries',
                  );
                },
              ),
              const SizedBox(height: 20),

              _buildLabelRow('Date of Birth'),
              _buildTextField(
                controller: _dobController,
                readOnly: true,
                onTap: () {
                  FeedbackService.lightImpact();
                  _selectDate(context);
                },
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
                onTap: () {
                  FeedbackService.lightImpact();
                  AndroidToastService.show(
                    context,
                    'Contact developer for phone number update queries',
                  );
                },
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
                    FeedbackService.mediumImpact();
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
                      final colorToSave = _themeColor.isNotEmpty
                          ? _themeColor
                          : UserAccountService.defaultPfpColorForName(_firstNameController.text);
                      StorageService.setString('user_name', _firstNameController.text);
                      StorageService.setString('user_dob', _dobController.text);
                      StorageService.setString('user_pfp_base64', _pfpBase64);
                      StorageService.setString('user_pfp_color', colorToSave);
                      UserAccountService.syncActiveUserProfile();
                    }
                    
                    final messenger = ScaffoldMessenger.of(context);
                    messenger.hideCurrentSnackBar();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          hasChanges ? 'Profile updated successfully' : 'No changes to save',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                        ),
                        duration: const Duration(seconds: 2),
                        backgroundColor: hasChanges ? AppTheme.successColor : const Color(0xFF2C2C35),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
