import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

class SignupScreen extends StatefulWidget {
  final bool animateLogo;
  const SignupScreen({super.key, this.animateLogo = false});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  final _contactController = TextEditingController();
  final _passwordController = TextEditingController();

  late AnimationController _animationController;
  bool _isPopping = false;
  bool _obscurePassword = true;

  // Password validation states
  bool _hasMinLength = false;
  bool _hasUpperAndLower = false;
  bool _hasNumber = false;
  bool _hasSpecialChar = false;

  // Country code state
  String _selectedCountryCode = '+91';

  final List<Map<String, String>> _countries = [
    {'name': 'Australia', 'code': '+61'},
    {'name': 'Brazil', 'code': '+55'},
    {'name': 'Canada', 'code': '+1'},
    {'name': 'China', 'code': '+86'},
    {'name': 'France', 'code': '+33'},
    {'name': 'Germany', 'code': '+49'},
    {'name': 'India', 'code': '+91'},
    {'name': 'Italy', 'code': '+39'},
    {'name': 'Japan', 'code': '+81'},
    {'name': 'Mexico', 'code': '+52'},
    {'name': 'Netherlands', 'code': '+31'},
    {'name': 'New Zealand', 'code': '+64'},
    {'name': 'United Kingdom', 'code': '+44'},
    {'name': 'United States', 'code': '+1'},
  ];

  final List<String> _allowedDomains = [
    '@gmail.com',
    '@yahoo.com',
    '@outlook.com',
    '@hotmail.com',
    '@icloud.com',
    '@aol.com',
    '@protonmail.com',
    '@proton.me',
    '@zoho.com',
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _animationController.forward();
    _passwordController.addListener(_validatePassword);
  }

  void _validatePassword() {
    final pw = _passwordController.text;
    setState(() {
      _hasMinLength = pw.length >= 8;
      _hasUpperAndLower =
          pw.contains(RegExp(r'[A-Z]')) && pw.contains(RegExp(r'[a-z]'));
      _hasNumber = pw.contains(RegExp(r'[0-9]'));
      _hasSpecialChar = pw.contains(
        RegExp(r'''[!@#\$&*~`%^()_\-+={\[}\]:;"'<,>.?/|\\ ]'''),
      );
    });
  }

  bool _isPasswordValid() {
    return _hasMinLength && _hasUpperAndLower && _hasNumber && _hasSpecialChar;
  }

  bool _isEmailValid(String email) {
    if (email.isEmpty || !email.contains('@')) return false;
    final domain = email.substring(email.indexOf('@')).toLowerCase();
    return _allowedDomains.contains(domain);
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

  bool _isPhoneNumberValid(String countryCode, String number) {
    if (number.isEmpty) return false;
    // Clean number (remove non-digits just in case)
    final cleanNumber = number.replaceAll(RegExp(r'[^0-9]'), '');
    
    switch (countryCode) {
      case '+91': // India
      case '+1':  // US/Canada
      case '+44': // UK
      case '+52': // Mexico
        return cleanNumber.length == 10;
      case '+61': // Australia
      case '+33': // France
      case '+31': // Netherlands
        return cleanNumber.length == 9;
      case '+55': // Brazil
      case '+49': // Germany
      case '+81': // Japan
        return cleanNumber.length >= 10 && cleanNumber.length <= 11;
      case '+86': // China
        return cleanNumber.length == 11;
      case '+39': // Italy
        return cleanNumber.length >= 9 && cleanNumber.length <= 10;
      case '+64': // New Zealand
        return cleanNumber.length >= 8 && cleanNumber.length <= 10;
      default:
        return cleanNumber.length >= 8 && cleanNumber.length <= 15;
    }
  }

  int _getMaxPhoneNumberLength(String countryCode) {
    switch (countryCode) {
      case '+91': case '+1': case '+44': case '+52': return 10;
      case '+61': case '+33': case '+31': return 9;
      case '+86': return 11;
      case '+55': case '+49': case '+81': return 11;
      case '+39': case '+64': return 10;
      default: return 15;
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _contactController.dispose();
    _passwordController.removeListener(_validatePassword);
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final dob = _dobController.text.trim();
    final phone = _contactController.text.trim();
    
    if (name.isEmpty) {
      _showError('Please enter your name');
      return;
    }
    if (!_isEmailValid(email)) {
      _showError('Please enter a valid email id');
      return;
    }
    if (!_isAgeValid(dob)) {
      _showError('You must be at least 12 years old to create an account');
      return;
    }
    if (!_isPhoneNumberValid(_selectedCountryCode, phone)) {
      _showError('Please enter a valid phone number');
      return;
    }
    if (!_isPasswordValid()) {
      _showError('Please satisfy all password requirements');
      return;
    }

    // Save to local storage
    await StorageService.setString('user_name', name);
    await StorageService.setString('user_email', email);
    await StorageService.setString('user_dob', dob);
    await StorageService.setString('user_phone', '$_selectedCountryCode $phone');
    await StorageService.setString('user_password', _passwordController.text);

    // Prompt OS to save password
    TextInput.finishAutofillContext();

    // Navigate back to login
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account created successfully! Please log in.'),
          backgroundColor: AppTheme.successColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go('/login', extra: {'email': email});
    }
  }

  // Helper method for staggered slide-down animations
  Widget _buildAnimatedFormElement(Widget child, int index) {
    final startDelay = index * 0.08;
    final animation = CurvedAnimation(
      parent: _animationController,
      curve: Interval(startDelay, 1.0, curve: Curves.easeOutCubic),
      reverseCurve: Interval(0.0, 1.0 - startDelay, curve: Curves.easeInCubic),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, -0.5),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(opacity: animation, child: child),
    );
  }

  Widget _buildPasswordRequirement(String text, bool isMet, bool hasStartedTyping) {
    final color = isMet 
        ? AppTheme.successColor 
        : (hasStartedTyping ? Colors.red : Colors.grey[500]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle : (hasStartedTyping ? Icons.cancel : Icons.radio_button_unchecked),
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isMet ? AppTheme.primaryTextColor : color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _isPopping,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (widget.animateLogo) {
          await _animationController.reverse();
        }
        if (context.mounted) {
          setState(() {
            _isPopping = true;
          });
          Future.microtask(() {
            if (context.mounted) {
              context.pop();
            }
          });
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Background Gradient
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF5B21B6), AppTheme.brandColor],
                ),
              ),
            ),

            // Background Abstract Shapes
            Positioned(
              top: -100,
              right: -50,
              child: Transform.rotate(
                angle: -0.5,
                child: Container(
                  width: 150,
                  height: 400,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
            ),

            // Animated Logo (Sliding up from behind) - Hidden behind full screen card
            Positioned(
              top:
                  MediaQuery.of(context).padding.top +
                          (MediaQuery.of(context).size.height * 0.22 - 110) /
                              2 >
                      MediaQuery.of(context).padding.top
                  ? MediaQuery.of(context).padding.top +
                        (MediaQuery.of(context).size.height * 0.22 - 110) / 2
                  : MediaQuery.of(context).padding.top + 16,
              left: 0,
              right: 0,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: widget.animateLogo
                          ? const Offset(0, 3.5)
                          : Offset.zero,
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: _animationController,
                        curve: Curves.easeOutCubic,
                        reverseCurve: Curves.easeInCubic,
                      ),
                    ),
                child: Align(
                  alignment: Alignment.center,
                  child: GestureDetector(
                    onTap: () => context.go('/welcome'),
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Transform.translate(
                          offset: const Offset(
                            0,
                            5,
                          ), // Visually center the cropped logo
                          child: SizedBox(
                            width: 60,
                            height: 60, // Constrain height to clip the wordmark
                            child: ClipRect(
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: SvgPicture.asset(
                                  'assets/images/logo-symbol.svg',
                                  width: 60,
                                  fit: BoxFit.fitWidth,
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
            ),

            // Bottom White Card with Hero (Full Screen)
            Align(
              alignment: Alignment.bottomCenter,
              child: Hero(
                tag: 'auth_background',
                child: Material(
                  color: Colors.white,
                  child: SizedBox(
                    height: MediaQuery.of(context)
                        .size
                        .height, // Full screen morph
                    // Removed decoration since Material provides the white background
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(
                        left: 32.0,
                        right: 32.0,
                        top: MediaQuery.of(context).padding.top + 24.0,
                        bottom: 32.0,
                      ),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                          _buildAnimatedFormElement(
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Transform.translate(
                                offset: const Offset(-12, 0), // Pull it left so it visually aligns with the 32px padding margin
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.arrow_back,
                                    color: Colors.black87,
                                  ),
                                  onPressed: () => context.go('/welcome'),
                                ),
                              ),
                            ),
                            0,
                          ),
                          _buildAnimatedFormElement(
                            Column(
                              children: [
                                Text(
                                  'Create an account',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        color: AppTheme.brandDeepColor,
                                        fontWeight: FontWeight.w800,
                                      ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Join SplitBugs to track expenses',
                                  style: TextStyle(color: Colors.grey[600]),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                            0,
                          ),
                          const SizedBox(height: 24),

                          // Name Field
                          _buildAnimatedFormElement(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Name',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _nameController,
                                  autofillHints: const [AutofillHints.name],
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                                  ],
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. John Doe',
                                  ),
                                  textCapitalization: TextCapitalization.words,
                                ),
                              ],
                            ),
                            1,
                          ),
                          const SizedBox(height: 16),

                          // Email Field
                          _buildAnimatedFormElement(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Email address',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _emailController,
                                  autofillHints: const [AutofillHints.email],
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. johndoe@example.com',
                                  ),
                                  keyboardType: TextInputType.emailAddress,
                                ),
                              ],
                            ),
                            2,
                          ),
                          const SizedBox(height: 16),

                          // Date of Birth Field
                          _buildAnimatedFormElement(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Date of Birth',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _dobController,
                                  decoration: InputDecoration(
                                    hintText: 'dd/mm/yyyy',
                                    suffixIcon: IconButton(
                                      icon: const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () async {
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
                                        final date = await showDatePicker(
                                          context: context,
                                          initialDate: initial,
                                          firstDate: DateTime(1900),
                                          lastDate: today,
                                        );
                                        if (date != null) {
                                          setState(() {
                                            _dobController.text =
                                                "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                  readOnly: true, // Prevent manual typing since we have a picker
                                  autofillHints: const [AutofillHints.birthday],
                                  onTap: () async {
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
                                    final date = await showDatePicker(
                                      context: context,
                                      initialDate: initial,
                                      firstDate: DateTime(1900),
                                      lastDate: today,
                                    );
                                    if (date != null) {
                                      setState(() {
                                        _dobController.text =
                                            "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
                                      });
                                    }
                                  },
                                  keyboardType: TextInputType.datetime,
                                ),
                              ],
                            ),
                            3,
                          ),
                          const SizedBox(height: 16),

                          // Contact Number Field
                          _buildAnimatedFormElement(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Contact Number',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _contactController,
                                  decoration: InputDecoration(
                                    prefixIcon: InkWell(
                                      onTap: () {
                                        showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          backgroundColor: Colors.transparent,
                                          builder: (context) {
                                            String searchQuery = '';
                                            return StatefulBuilder(
                                              builder: (context, setModalState) {
                                                final filteredCountries =
                                                    _countries.where((c) {
                                                      return c['name']!
                                                              .toLowerCase()
                                                              .contains(
                                                                searchQuery
                                                                    .toLowerCase(),
                                                              ) ||
                                                          c['code']!.contains(
                                                            searchQuery,
                                                          );
                                                    }).toList();

                                                return Container(
                                                  height:
                                                      MediaQuery.of(context)
                                                          .size
                                                          .height *
                                                      0.75,
                                                  decoration: const BoxDecoration(
                                                    color:
                                                        AppTheme.surfaceColor,
                                                    borderRadius:
                                                        BorderRadius.vertical(
                                                          top: Radius.circular(
                                                            24,
                                                          ),
                                                        ),
                                                  ),
                                                  child: Column(
                                                    children: [
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets.all(
                                                              16.0,
                                                            ),
                                                        child: Row(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .spaceBetween,
                                                          children: [
                                                            const Text(
                                                              'Select Country',
                                                              style: TextStyle(
                                                                fontSize: 18,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                            ),
                                                            IconButton(
                                                              icon: const Icon(
                                                                Icons.close,
                                                              ),
                                                              onPressed: () =>
                                                                  Navigator.pop(
                                                                    context,
                                                                  ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 16.0,
                                                            ),
                                                        child: TextField(
                                                          decoration:
                                                              const InputDecoration(
                                                                hintText: 'Search country...',
                                                                prefixIcon: Icon(
                                                                  Icons.search,
                                                                ),
                                                              ),
                                                          onChanged: (val) {
                                                            setModalState(() {
                                                              searchQuery = val;
                                                            });
                                                          },
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        height: 16,
                                                      ),
                                                      Expanded(
                                                        child: ListView.builder(
                                                          itemCount:
                                                              filteredCountries
                                                                  .length,
                                                          itemBuilder: (context, index) {
                                                            final country =
                                                                filteredCountries[index];
                                                            return ListTile(
                                                              title: Text(
                                                                country['name']!,
                                                              ),
                                                              trailing: Text(
                                                                country['code']!,
                                                                style: const TextStyle(
                                                                  color: Colors
                                                                      .grey,
                                                                ),
                                                              ),
                                                              onTap: () {
                                                                setState(
                                                                  () => _selectedCountryCode =
                                                                      country['code']!,
                                                                );
                                                                Navigator.pop(
                                                                  context,
                                                                );
                                                              },
                                                            );
                                                          },
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                            );
                                          },
                                        );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12.0,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _selectedCountryCode,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              Icons.keyboard_arrow_down,
                                              size: 16,
                                              color: Colors.grey[600],
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              width: 1,
                                              height: 24,
                                              color: Colors.grey[300],
                                            ),
                                            const SizedBox(width: 8),
                                          ],
                                        ),
                                      ),
                                    ),
                                    hintText: 'XXXXXXXXXX',
                                  ),
                                  keyboardType: TextInputType.phone,
                                  autofillHints: const [AutofillHints.telephoneNumberNational],
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(_getMaxPhoneNumberLength(_selectedCountryCode)),
                                  ],
                                ),
                              ],
                            ),
                            4,
                          ),
                          const SizedBox(height: 16),

                          // Password Field
                          _buildAnimatedFormElement(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Password',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _passwordController,
                                  decoration: InputDecoration(
                                    hintText: '••••••••',
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                    ),
                                  ),
                                  obscureText: _obscurePassword,
                                  autofillHints: const [AutofillHints.newPassword],
                                ),
                              ],
                            ),
                            5,
                          ),
                          const SizedBox(height: 12),

                          // Password Requirements
                          _buildAnimatedFormElement(
                            Column(
                              children: [
                                _buildPasswordRequirement(
                                  'At least 8 characters',
                                  _hasMinLength,
                                  _passwordController.text.isNotEmpty,
                                ),
                                _buildPasswordRequirement(
                                  '1 uppercase & 1 lowercase',
                                  _hasUpperAndLower,
                                  _passwordController.text.isNotEmpty,
                                ),
                                _buildPasswordRequirement(
                                  '1 number',
                                  _hasNumber,
                                  _passwordController.text.isNotEmpty,
                                ),
                                _buildPasswordRequirement(
                                  '1 special character',
                                  _hasSpecialChar,
                                  _passwordController.text.isNotEmpty,
                                ),
                              ],
                            ),
                            6,
                          ),

                          const SizedBox(height: 24),

                          // Sign Up Button
                          _buildAnimatedFormElement(
                            ElevatedButton(
                              onPressed: _signup,
                              child: const Text('Sign up'),
                            ),
                            7,
                          ),
                          const SizedBox(height: 24),

                          // Divider
                          _buildAnimatedFormElement(
                            Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: Text(
                                    'OR SIGN UP WITH',
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            8,
                          ),
                          const SizedBox(height: 24),

                          // Google Sign Up Button
                          _buildAnimatedFormElement(
                            SizedBox(
                              width: double.infinity,
                              height: 40, // Standard Google button height
                              child: OutlinedButton(
                                onPressed: () {},
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      12,
                                    ), // Match app theme curve
                                  ),
                                  side: const BorderSide(
                                    color: Color(0xFF747775),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      'assets/images/google-logo.png',
                                      width: 30,
                                      height: 30,
                                    ),
                                    const SizedBox(width: 4), // Adjusted gap to compensate for the invisible padding in the PNG
                                    Text(
                                      'Sign up with Google',
                                      style: GoogleFonts.roboto(
                                        textStyle: const TextStyle(
                                          color: Color(0xFF1F1F1F),
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14, // Google uses 14px for 40px button
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            9,
                          ),

                          const SizedBox(height: 32),

                          // Login Link
                          _buildAnimatedFormElement(
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Already have an account? ",
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                GestureDetector(
                                  onTap: () => context.go('/login'),
                                  child: Text(
                                    'Log in',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppTheme.brandColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            10,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }
}
