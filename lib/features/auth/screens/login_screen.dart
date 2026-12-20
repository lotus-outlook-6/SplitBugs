import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/crypto_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/router/route_observers.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

class LoginScreen extends StatefulWidget {
  final bool animateLogo;
  final String? prefilledEmail;
  const LoginScreen({super.key, this.animateLogo = false, this.prefilledEmail});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin, RouteAware {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _welcomeAnimation;
  late Animation<double> _backAnimation;
  late Animation<double> _subtitleAnimation;
  bool _obscurePassword = true;
  bool _isPasswordPrefilled = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _welcomeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.05, 0.45, curve: Curves.easeOutCubic),
    );

    _backAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.22, 0.62, curve: Curves.easeOutCubic),
    );

    _subtitleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.42, 0.85, curve: Curves.easeOutCubic),
    );

    _animationController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemNavigator.routeInformationUpdated(uri: Uri.parse('/login'));
    });

    _passwordController.addListener(_onPasswordChanged);
    _checkAndLoadCredentials();
  }

  void _onPasswordChanged() {
    if (_isPasswordPrefilled) {
      // If the password was prefilled from storage, check if user erased the whole password
      if (_passwordController.text.isEmpty) {
        setState(() {
          _isPasswordPrefilled = false;
        });
      }
    } else {
      // Rebuild so eye icon appears when typed, disappears when empty
      setState(() {});
    }
  }

  void _checkAndLoadCredentials() {
    final hasLoggedInOnce = StorageService.getBool('has_logged_in_once') ?? false;
    final isLoggedOut = StorageService.getBool('is_logged_out') ?? false;

    // For 1st time login (or coming from signup), do NOT auto-insert email or password!
    // Only auto-insert if the user has logged in at least once before and then logged out.
    if (hasLoggedInOnce && isLoggedOut) {
      final savedEmail = StorageService.getString('user_email');
      final savedPassword = StorageService.getString('user_password');
      final plainSavedPassword =
          savedPassword != null && savedPassword.isNotEmpty ? CryptoService.decrypt(savedPassword) : '';

      if (savedEmail != null && savedEmail.isNotEmpty) {
        _emailController.text = savedEmail;
      }
      if (plainSavedPassword.isNotEmpty) {
        _passwordController.text = plainSavedPassword;
        _isPasswordPrefilled = true;
      }
    } else {
      _emailController.clear();
      _passwordController.clear();
      _isPasswordPrefilled = false;
    }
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
    // Replay word-by-word slide-down animation when returning to Login
    _animationController.forward(from: 0.0);
    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/login'));
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordChanged);
    authRouteObserver.unsubscribe(this);
    _animationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter both email and password');
      return;
    }

    final groupsProvider = context.read<GroupsProvider>();
    final activityProvider = context.read<ActivityProvider>();
    final notificationsProvider = context.read<NotificationsProvider>();

    final ok = await UserAccountService.authenticateAndActivate(email, password);

    if (ok) {
      await groupsProvider.reloadForCurrentUser();
      await activityProvider.reloadForCurrentUser();
      await notificationsProvider.reloadForCurrentUser();
      // Persist auth session so quitting from recent apps never logs the user out
      await StorageService.setBool('is_logged_in', true);
      await StorageService.setBool('has_logged_in_once', true);
      await StorageService.setBool('is_logged_out', false);

      // If app lock was auto-disabled due to 5 incorrect attempts, re-enable it upon successful login
      if (AppLockService.wasAutoDisabled()) {
        await AppLockService.setAppLockEnabled(true);
        await AppLockService.setWasAutoDisabled(false);
      }
      AppLockService.unlock();

      MainScreen.hasFinishedInitialSplash = false;
      MainScreen.showSplashFromLogin = true;

      if (!mounted) return;
      FocusScope.of(context).unfocus();
      TextInput.finishAutofillContext(shouldSave: true);
      context.go('/groups');
    } else {
      _showError('Invalid email or password');
    }
  }

  Widget _buildAnimatedFormElement(Widget child, int index) {
    final startDelay = (0.45 + (index * 0.07)).clamp(0.0, 0.88);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (context.mounted) {
          SystemNavigator.routeInformationUpdated(uri: Uri.parse('/welcome'));
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/welcome');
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
                    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/welcome'));
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/welcome');
                    }
                  },
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.only(
              left: 28.0,
              right: 28.0,
              top: 12.0,
              bottom: 24.0,
            ),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo Badge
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

                  const SizedBox(height: 18),

                  // Word-by-word slide-down animation for "Welcome Back"
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, -0.65),
                          end: Offset.zero,
                        ).animate(_welcomeAnimation),
                        child: FadeTransition(
                          opacity: _welcomeAnimation,
                          child: Text(
                            'Welcome ',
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
                        ).animate(_backAnimation),
                        child: FadeTransition(
                          opacity: _backAnimation,
                          child: Text(
                            'Back',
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

                  const SizedBox(height: 6),

                  // Left-to-right wipe reveal for "Log in to your account"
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
                      'Log in to your account',
                      style: GoogleFonts.plusJakartaSans(
                        color: secondaryTextColor,
                        fontSize: 15,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Email Field
                  _buildAnimatedFormElement(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Email',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _emailController,
                          autofillHints: const [AutofillHints.email],
                          style: GoogleFonts.plusJakartaSans(fontSize: 15),
                          decoration: InputDecoration(
                            hintText: 'Enter your email',
                            prefixIcon: Icon(
                              Icons.mail_outline_rounded,
                              color: secondaryTextColor,
                              size: 20,
                            ),
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ],
                    ),
                    0,
                  ),

                  const SizedBox(height: 16),

                  // Password Field
                  _buildAnimatedFormElement(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Password',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _passwordController,
                          obscureText: _isPasswordPrefilled ? true : _obscurePassword,
                          enableInteractiveSelection: !_isPasswordPrefilled,
                          contextMenuBuilder: _isPasswordPrefilled
                              ? (context, editableTextState) => const SizedBox.shrink()
                              : (context, editableTextState) => AdaptiveTextSelectionToolbar.editableText(
                                    editableTextState: editableTextState,
                                  ),
                          autofillHints: const [AutofillHints.password],
                          keyboardType: TextInputType.visiblePassword,
                          style: GoogleFonts.plusJakartaSans(fontSize: 15),
                          decoration: InputDecoration(
                            hintText: 'Enter your password',
                            prefixIcon: Icon(
                              Icons.lock_outline_rounded,
                              color: secondaryTextColor,
                              size: 20,
                            ),
                            suffixIcon: (_isPasswordPrefilled || _passwordController.text.isEmpty)
                                ? null
                                : IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: secondaryTextColor,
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
                        ),
                      ],
                    ),
                    1,
                  ),

                  const SizedBox(height: 24),

                  // Login Button
                  _buildAnimatedFormElement(
                    ElevatedButton(
                      onPressed: () {
                        FeedbackService.mediumImpact();
                        _login();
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
                        'Log in',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    2,
                  ),

                  const SizedBox(height: 20),

                  // Divider
                  _buildAnimatedFormElement(
                    Row(
                      children: [
                        Expanded(
                          child: Divider(color: theme.dividerColor),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            'OR LOGIN WITH',
                            style: GoogleFonts.plusJakartaSans(
                              color: secondaryTextColor.withValues(alpha: 0.7),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(color: theme.dividerColor),
                        ),
                      ],
                    ),
                    3,
                  ),

                  const SizedBox(height: 20),

                  // Google Login Button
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
                                'Sign in with Google',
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
                    4,
                  ),

                  const SizedBox(height: 24),

                  // Sign Up Link
                  _buildAnimatedFormElement(
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Don't have an account? ",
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
                              SystemNavigator.routeInformationUpdated(uri: Uri.parse('/signup'));
                              context.push('/signup', extra: {'animateLogo': true, 'fromLogin': true});
                            },
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6.0,
                                horizontal: 2.0,
                              ),
                              child: Text(
                                'Sign up',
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
                    5,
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
