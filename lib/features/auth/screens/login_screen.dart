import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  final bool animateLogo;
  const LoginScreen({super.key, this.animateLogo = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late AnimationController _animationController;
  bool _isPopping = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000), // Match signup timing
    );
    // Start form animations automatically
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    context.go('/main');
  }

  Widget _buildSocialIcon(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: Colors.white, size: 28),
    );
  }

  // Helper method for staggered slide-down animations
  Widget _buildAnimatedFormElement(Widget child, int index) {
    final startDelay = index * 0.1;
    final animation = CurvedAnimation(
      parent: _animationController,
      curve: Interval(startDelay, 1.0, curve: Curves.easeOutBack),
      reverseCurve: Interval(0.0, 1.0 - startDelay, curve: Curves.easeIn),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, -0.5),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(
        opacity: animation,
        child: child,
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
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF3E8FF), // Light purple
                    Color(0xFFE0E7FF), // Light blue
                  ],
                ),
              ),
            ),
            
            // Animated Logo (Sliding up from behind)
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: widget.animateLogo ? const Offset(0, 3.5) : Offset.zero,
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: _animationController,
                  curve: Curves.easeOutCubic,
                  reverseCurve: Curves.easeInCubic,
                )),
                child: Align(
                  alignment: Alignment.center,
                  child: Hero(
                    tag: 'auth_logo',
                    child: Container(
                      padding: const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 0),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(
                        width: 80,
                        height: 80, // Constrain height to clip the wordmark
                        child: ClipRect(
                          child: Align(
                            alignment: Alignment.topCenter,
                            heightFactor: 0.65, // Only show top 65% of SVG
                            child: SvgPicture.asset(
                              'assets/images/logo-symbol.svg',
                              width: 80,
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
                  color: Colors.transparent,
                  child: Container(
                    height: MediaQuery.of(context).size.height * 0.65, // slightly smaller than signup
                    padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildAnimatedFormElement(
                            Text(
                              'Welcome Back',
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: AppTheme.brandDeepColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 32,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            0,
                          ),
                          const SizedBox(height: 8),
                          _buildAnimatedFormElement(
                            Text(
                              'Login to your account',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            1,
                          ),
                          const SizedBox(height: 32),
                          _buildAnimatedFormElement(
                            TextField(
                              controller: _emailController,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                hintText: 'Enter your email',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              keyboardType: TextInputType.emailAddress,
                            ),
                            2,
                          ),
                          const SizedBox(height: 16),
                          _buildAnimatedFormElement(
                            TextField(
                              controller: _passwordController,
                              decoration: const InputDecoration(
                                labelText: 'Password',
                                hintText: 'Enter your password',
                                prefixIcon: Icon(Icons.lock_outline),
                              ),
                              obscureText: true,
                            ),
                            3,
                          ),
                          const SizedBox(height: 32),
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
                                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                  child: Text('or', style: TextStyle(color: Colors.grey[500])),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            5,
                          ),
                          const SizedBox(height: 24),
                          
                          // Social Icons placeholder
                          _buildAnimatedFormElement(
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildSocialIcon(Icons.apple, Colors.black),
                                const SizedBox(width: 24),
                                _buildSocialIcon(Icons.g_mobiledata, const Color(0xFFEA4335)),
                                const SizedBox(width: 24),
                                _buildSocialIcon(Icons.facebook, const Color(0xFF1877F2)),
                              ],
                            ),
                            6,
                          ),
                          
                          const SizedBox(height: 24),
                          _buildAnimatedFormElement(
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Don't have an account? ",
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                GestureDetector(
                                  onTap: () => context.go('/signup'), // no extra here to skip logo slide
                                  child: Text(
                                    'Sign up',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
          ],
        ),
      ),
    );
  }
}
