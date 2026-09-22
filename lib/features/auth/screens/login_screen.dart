import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

class LoginScreen extends StatefulWidget {
  final bool animateLogo;
  final String? prefilledEmail;
  const LoginScreen({super.key, this.animateLogo = false, this.prefilledEmail});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late AnimationController _animationController;
  bool _isPopping = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    // Start form animations automatically
    _animationController.forward();
    
    if (widget.prefilledEmail != null) {
      _emailController.text = widget.prefilledEmail!;
    } else {
      _loadSavedEmail();
    }
  }

  Future<void> _loadSavedEmail() async {
    final savedEmail = StorageService.getString('user_email');
    if (savedEmail != null && savedEmail.isNotEmpty) {
      setState(() {
        _emailController.text = savedEmail;
      });
    }
  }

  @override
  void dispose() {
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

    final savedEmail = StorageService.getString('user_email');
    final savedPassword = StorageService.getString('user_password');

    if (savedEmail == email && savedPassword == password) {
      TextInput.finishAutofillContext();
      if (context.mounted) {
        context.go('/groups');
      }
    } else {
      _showError('Invalid email or password');
    }
  }

  // Helper method for staggered slide-down animations
  Widget _buildAnimatedFormElement(Widget child, int index) {
    // Calculate a staggered delay based on the index
    final startDelay = index * 0.1;
    final animation = CurvedAnimation(
      parent: _animationController,
      // Use easeOutCubic to prevent the rubber banding bounce
      curve: Interval(startDelay, 1.0, curve: Curves.easeOutCubic),
      reverseCurve: Interval(0.0, 1.0 - startDelay, curve: Curves.easeInCubic),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, -0.5), // slide from slightly above
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(opacity: animation, child: child),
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
                  colors: [
                    Color(0xFF5B21B6), // Deep Purple
                    AppTheme.brandColor, // Indigo
                  ],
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

            // Animated Logo (Premium morph-in)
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
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: _animationController,
                  curve: const Interval(0.0, 0.8, curve: Curves.easeOut),
                ),
                child: ScaleTransition(
                  scale:
                      Tween<double>(
                        begin: widget.animateLogo ? 0.8 : 1.0,
                        end: 1.0,
                      ).animate(
                        CurvedAnimation(
                          parent: _animationController,
                          curve: Curves.easeOutBack,
                        ),
                      ),
                  child: SlideTransition(
                    position:
                        Tween<Offset>(
                          begin: widget.animateLogo
                              ? const Offset(0, 0.3)
                              : Offset.zero,
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: _animationController,
                            curve: Curves.easeOutCubic,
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
                                height:
                                    60, // Constrain height to clip the wordmark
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
              ),
            ),

            // Bottom White Card with Hero
            Align(
              alignment: Alignment.bottomCenter,
              child: Hero(
                tag: 'auth_background',
                child: Material(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(40),
                  ),
                  child: SizedBox(
                    height:
                        MediaQuery.of(context).size.height *
                        0.78, // Same as create account
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32.0,
                        vertical: 40.0,
                      ),
                      physics: const BouncingScrollPhysics(),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                          _buildAnimatedFormElement(
                            Text(
                              'Welcome Back',
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    color: AppTheme.brandDeepColor,
                                    fontWeight: FontWeight.w800,
                                  ),
                              textAlign: TextAlign.center,
                            ),
                            0,
                          ),
                          const SizedBox(height: 8),
                          _buildAnimatedFormElement(
                            Text(
                              'Login to your account',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            1,
                          ),
                          const SizedBox(height: 48),

                          // Email Field
                          _buildAnimatedFormElement(
                            TextField(
                              controller: _emailController,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(
                                hintText: 'Email',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              keyboardType: TextInputType.emailAddress,
                            ),
                            2,
                          ),
                          const SizedBox(height: 16),

                          // Password Field
                          _buildAnimatedFormElement(
                            TextField(
                              controller: _passwordController,
                              autofillHints: const [AutofillHints.password],
                              decoration: const InputDecoration(
                                hintText: 'Password',
                                prefixIcon: Icon(Icons.lock_outline),
                              ),
                              obscureText: true,
                            ),
                            3,
                          ),
                          const SizedBox(height: 32),

                          // Login Button
                          _buildAnimatedFormElement(
                            ElevatedButton(
                              onPressed: _login,
                              child: const Text('Login'),
                            ),
                            4,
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
                                    'OR LOGIN WITH',
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            5,
                          ),
                          const SizedBox(height: 24),

                          // Google Login Button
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
                                      'Sign in with Google',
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
                            6,
                          ),

                          const SizedBox(height: 32),

                          // Sign Up Link
                          _buildAnimatedFormElement(
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Don't have an account? ",
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                  GestureDetector(
                                    onTap: () => context.go('/signup'),
                                    child: Text(
                                      'Sign up',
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
                              7,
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
