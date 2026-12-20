import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';
import 'package:splitsbug_app/core/router/route_observers.dart';
import 'package:splitsbug_app/core/utils/email_utils.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

class SignupScreen extends StatefulWidget {
  final bool animateLogo;
  final bool fromLogin;
  const SignupScreen({super.key, this.animateLogo = false, this.fromLogin = true});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin, RouteAware {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  final _contactController = TextEditingController();
  final _passwordController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _createAnimation;
  late Animation<double> _anAnimation;
  late Animation<double> _accountAnimation;
  late Animation<double> _subtitleAnimation;
  late ScrollController _scrollController;
  final GlobalKey _headingKey = GlobalKey();
  bool _isScrolled = false;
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

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    // The top bar title appears the moment "Create an account" scrolls out of view (offset >= 120)
    final isScrolled = _scrollController.offset >= 120;
    if (isScrolled != _isScrolled) {
      setState(() {
        _isScrolled = isScrolled;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _createAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.05, 0.45, curve: Curves.easeOutCubic),
    );

    _anAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.18, 0.58, curve: Curves.easeOutCubic),
    );

    _accountAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.30, 0.70, curve: Curves.easeOutCubic),
    );

    _subtitleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.42, 0.85, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
    _passwordController.addListener(_validatePassword);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemNavigator.routeInformationUpdated(uri: Uri.parse('/signup'));
    });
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
    return EmailUtils.isValidEmail(email);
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is ModalRoute<void>) {
      authRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/signup'));
  }

  @override
  void dispose() {
    authRouteObserver.unsubscribe(this);
    _animationController.dispose();
    _scrollController.dispose();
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

    final groupsProvider = context.read<GroupsProvider>();
    final activityProvider = context.read<ActivityProvider>();
    final notificationsProvider = context.read<NotificationsProvider>();

    // Save per-user account record & reset active user scope cleanly
    await UserAccountService.registerUser(
      name: name,
      email: email,
      dob: dob,
      phone: '$_selectedCountryCode $phone',
      password: _passwordController.text,
    );

    await groupsProvider.reloadForCurrentUser();
    await activityProvider.reloadForCurrentUser();
    await notificationsProvider.reloadForCurrentUser();

    // Reset login states so 1st time login does NOT auto-insert email or password
    await StorageService.setBool('is_logged_in', false);
    await StorageService.setBool('has_logged_in_once', false);
    await StorageService.setBool('is_logged_out', false);
    AppLockService.reset();

    if (!mounted) return;
    // Dismiss keyboard and prompt OS to save credentials to password manager
    FocusScope.of(context).unfocus();
    TextInput.finishAutofillContext(shouldSave: true);

    // Request Android 13+ notification permission right after signup
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await const MethodChannel('com.splitsbug/permissions')
            .invokeMethod<bool>('requestNotificationPermission');
      } catch (_) {}
    }

    // Navigate back to login (clean fields, no auto-insert for 1st time)
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Account created successfully! Please log in.'),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/login'));
    context.go('/login');
  }

  // Helper method for staggered slide-down animations
  Widget _buildAnimatedFormElement(Widget child, int index) {
    final startDelay = (0.45 + (index * 0.05)).clamp(0.0, 0.90);
    final endDelay = (startDelay + 0.32).clamp(0.0, 1.0);
    final animation = CurvedAnimation(
      parent: _animationController,
      curve: Interval(startDelay, endDelay, curve: Curves.easeOutCubic),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, -0.25),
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
              color: isMet ? Theme.of(context).colorScheme.onSurface : color,
            ),
          ),
        ],
      ),
    );
  }

  void _showCountryPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredCountries = _countries.where((c) {
              return c['name']!.toLowerCase().contains(searchQuery.toLowerCase()) ||
                  c['code']!.contains(searchQuery);
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.72,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Centered Pill Drag Handle
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(top: 12, bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Select Country',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Search field
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Search countries...',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Theme.of(context).dividerColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Theme.of(context).dividerColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppTheme.brandColor, width: 1.5),
                            ),
                          ),
                          onChanged: (val) {
                            setModalState(() {
                              searchQuery = val;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Country Card List
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          itemCount: filteredCountries.length,
                          itemBuilder: (context, index) {
                            final country = filteredCountries[index];
                            final isSelected = country['code'] == _selectedCountryCode;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.brandColor.withValues(alpha: 0.08)
                                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                                border: isSelected
                                    ? Border.all(color: AppTheme.brandColor, width: 1.5)
                                    : null,
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                                title: Text(
                                  country['name']!,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    fontSize: 15,
                                  ),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.brandColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    country['code']!,
                                    style: GoogleFonts.plusJakartaSans(
                                      color: AppTheme.brandColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                onTap: () {
                                  FeedbackService.selectionClick();
                                  setState(() => _selectedCountryCode = country['code']!);
                                  Navigator.pop(context);
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (context.mounted) {
          SystemNavigator.routeInformationUpdated(uri: Uri.parse('/login'));
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/login');
          }
        }
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leadingWidth: 68,
          leading: Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Center(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.scaffoldBackgroundColor,
                  border: Border.all(color: theme.dividerColor, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.arrow_back,
                    color: theme.colorScheme.onSurface,
                    size: 22,
                  ),
                  onPressed: () {
                    FeedbackService.lightImpact();
                    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/login'));
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/login');
                    }
                  },
                ),
              ),
            ),
          ),
          title: AnimatedSlide(
            offset: _isScrolled ? Offset.zero : const Offset(0, 0.45),
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _isScrolled ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: Text(
                'Create an account',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
          centerTitle: true,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1.0),
            child: AnimatedOpacity(
              opacity: _isScrolled ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Divider(
                height: 1,
                thickness: 1,
                color: theme.dividerColor,
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.only(
              left: 28.0,
              right: 28.0,
              top: 12.0,
              bottom: 32.0,
            ),
            child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Logo Badge
                    Center(
                      child: Container(
                        width: 76,
                        height: 76,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: theme.dividerColor,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: SvgPicture.asset(
                          Theme.of(context).brightness == Brightness.dark
                              ? 'assets/images/logo-symbol-dark.svg'
                              : 'assets/images/logo-symbol.svg',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Word-by-word slide-down animation for "Create an account"
                    Row(
                      key: _headingKey,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, -0.65),
                            end: Offset.zero,
                          ).animate(_createAnimation),
                          child: FadeTransition(
                            opacity: _createAnimation,
                            child: Text(
                              'Create ',
                              style: GoogleFonts.plusJakartaSans(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                                fontSize: 28,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                        ),
                        SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, -0.65),
                            end: Offset.zero,
                          ).animate(_anAnimation),
                          child: FadeTransition(
                            opacity: _anAnimation,
                            child: Text(
                              'an ',
                              style: GoogleFonts.plusJakartaSans(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                                fontSize: 28,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                        ),
                        SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, -0.65),
                            end: Offset.zero,
                          ).animate(_accountAnimation),
                          child: FadeTransition(
                            opacity: _accountAnimation,
                            child: Text(
                              'account',
                              style: GoogleFonts.plusJakartaSans(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                                fontSize: 28,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Left-to-right wipe reveal for "Join SplitBugs to track expenses"
                    AnimatedBuilder(
                      animation: _subtitleAnimation,
                      builder: (context, child) {
                        final progress = _subtitleAnimation.value;
                        return Opacity(
                          opacity: progress.clamp(0.0, 1.0),
                          child: ShaderMask(
                            shaderCallback: (bounds) {
                              final leadEdge = (progress * 1.3).clamp(0.0, 1.0);
                              final trailEdge = (progress * 1.3 - 0.28).clamp(0.0, 1.0);
                              return LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: const [Colors.black, Colors.black, Colors.transparent],
                                stops: [0.0, trailEdge, leadEdge],
                              ).createShader(bounds);
                            },
                            blendMode: BlendMode.dstIn,
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        'Join SplitBugs to track expenses',
                        style: GoogleFonts.plusJakartaSans(
                          color: secondaryTextColor,
                          fontSize: 15,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 32),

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
                                        final date = await showDatePicker(
                                          context: context,
                                          initialDate: initial,
                                          firstDate: DateTime(1900),
                                          lastDate: today,
                                        );
                                        if (date != null) {
                                          FeedbackService.selectionClick();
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
                                    final date = await showDatePicker(
                                      context: context,
                                      initialDate: initial,
                                      firstDate: DateTime(1900),
                                      lastDate: today,
                                    );
                                    if (date != null) {
                                      FeedbackService.selectionClick();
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
                                    prefixIcon: MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: InkWell(
                                        onTap: () {
                                          FeedbackService.lightImpact();
                                          _showCountryPicker(context);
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
                                  autofillHints: const [AutofillHints.newPassword],
                                  keyboardType: TextInputType.visiblePassword,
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
                                        FeedbackService.selectionClick();
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                    ),
                                  ),
                                  obscureText: _obscurePassword,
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
                              onPressed: () {
                                FeedbackService.mediumImpact();
                                _signup();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.brandColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                'Sign up',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            7,
                          ),
                          const SizedBox(height: 24),

                          // Divider
                          _buildAnimatedFormElement(
                            Row(
                              children: [
                                Expanded(child: Divider(color: theme.dividerColor)),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: Text(
                                    'OR SIGN UP WITH',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: secondaryTextColor.withValues(alpha: 0.7),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                Expanded(child: Divider(color: theme.dividerColor)),
                              ],
                            ),
                            8,
                          ),
                          const SizedBox(height: 24),

                          // Google Sign Up Button
                          _buildAnimatedFormElement(
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: OutlinedButton(
                                  onPressed: () {
                                    FeedbackService.lightImpact();
                                  },
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: theme.dividerColor),
                                    backgroundColor: theme.colorScheme.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(
                                        'assets/images/google-logo.png',
                                        width: 26,
                                        height: 26,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Sign up with Google',
                                        style: GoogleFonts.plusJakartaSans(
                                          color: theme.colorScheme.onSurface,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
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
                                  style: GoogleFonts.plusJakartaSans(
                                    color: secondaryTextColor,
                                    fontSize: 14,
                                  ),
                                ),
                                MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: GestureDetector(
                                    onTap: () {
                                      FeedbackService.lightImpact();
                                      SystemNavigator.routeInformationUpdated(uri: Uri.parse('/login'));
                                      if (widget.fromLogin && context.canPop()) {
                                        context.pop();
                                      } else {
                                        context.pushReplacement('/login');
                                      }
                                    },
                                    behavior: HitTestBehavior.opaque,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6.0,
                                        horizontal: 2.0,
                                      ),
                                      child: Text(
                                        'Log in',
                                        style: GoogleFonts.plusJakartaSans(
                                          color: AppTheme.brandColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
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
    );
  }
}
