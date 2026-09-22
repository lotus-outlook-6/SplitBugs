import 'package:flutter/material.dart';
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

    if (mounted) {
      setState(() {
        _firstNameController.text = name;
        _emailController.text = email;
        _dobController.text = dob;
        _contactController.text = number;
        _phonePrefix = prefix;
        _initialFirstName = name;
        _initialDob = dob;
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
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.brandColor,
              onPrimary: Colors.white,
              onSurface: Colors.black,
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

  Widget _buildLabelRow(String label, {bool isLocked = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: Color(0xFF1F1F1F)),
          ),
          if (isLocked)
            Row(
              children: [
                Icon(Icons.lock_outline, size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 4),
                Text(
                  'Locked',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey.shade500),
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
    return Container(
      decoration: BoxDecoration(
        color: fillColor ?? Colors.white,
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
              color: readOnly && onTap == null ? Colors.grey.shade500 : const Color(0xFF1F1F1F),
            ),
            decoration: InputDecoration(
              prefixIcon: prefix,
              suffixIcon: suffix,
              hintText: hintText,
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15, fontWeight: FontWeight.w400),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: readOnly ? Colors.grey.withValues(alpha: 0.2) : AppTheme.brandColor, width: readOnly ? 1 : 1.5),
              ),
              filled: fillColor != null,
              fillColor: fillColor,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        titleSpacing: 24,
        title: Row(
          children: [
            Container(
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.arrow_back, color: Color(0xFF1F1F1F), size: 24),
                onPressed: () {
                  context.pop();
                },
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Edit Profile',
              style: TextStyle(
                color: Color(0xFF1F1F1F),
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: Colors.grey.withValues(alpha: 0.2),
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
          Stack(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppTheme.brandColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.person,
                    size: 48,
                    color: AppTheme.brandColor,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.camera_alt_outlined, size: 16, color: Color(0xFF1F1F1F)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'JPEG and PNG only, max 3MB.',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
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
                fillColor: const Color(0xFFF9FAFB),
              ),
              const SizedBox(height: 20),

              _buildLabelRow('Date of Birth'),
              _buildTextField(
                controller: _dobController,
                readOnly: true,
                onTap: () => _selectDate(context),
                hintText: 'dd/mm/yyyy',
                suffix: Icon(Icons.calendar_today_outlined, color: Colors.grey.shade600, size: 20),
              ),
              const SizedBox(height: 20),

              _buildLabelRow('Contact Number', isLocked: true),
              _buildTextField(
                controller: _contactController,
                readOnly: true,
                fillColor: const Color(0xFFF9FAFB),
                hintText: 'XXXXXXXXXX',
                prefix: IntrinsicHeight(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 16),
                      Text(_phonePrefix, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: Colors.grey)),
                      const SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.grey.shade400),
                      const SizedBox(width: 12),
                      VerticalDivider(color: Colors.grey.withValues(alpha: 0.2), width: 1, indent: 12, endIndent: 12),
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
                                       _dobController.text != _initialDob;
                    
                    if (hasChanges) {
                      StorageService.setString('user_name', _firstNameController.text);
                      StorageService.setString('user_dob', _dobController.text);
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
