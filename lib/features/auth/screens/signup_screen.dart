import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class SignupScreen extends StatefulWidget {
  final bool animateLogo;
  const SignupScreen({super.key, this.animateLogo = false});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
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
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _signup() {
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
      curve: Interval(startDelay, 1.0, curve: Curves.easeOutCubic),
      reverseCurve: Interval(0.0, 1.0 - startDelay, curve: Curves.easeInCubic),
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
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color(0xFF5B21B6),
                    AppTheme.brandColor,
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
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(100),
                ),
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
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Transform.translate(
                      offset: const Offset(0, 5), // Visually center the cropped logo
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

          // Bottom White Card with Hero
            Align(
              alignment: Alignment.bottomCenter,
              child: Hero(
                tag: 'auth_background',
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    height: MediaQuery.of(context).size.height * 0.75, // Take up 75% of screen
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
                              'Create Account',
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: AppTheme.brandDeepColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 32,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            0,
                          ),
                          const SizedBox(height: 32),
                          _buildAnimatedFormElement(
                            TextField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                hintText: 'Enter your name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              textCapitalization: TextCapitalization.words,
                            ),
                            1,
                          ),
                          const SizedBox(height: 16),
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
                                hintText: 'Create a password',
                                prefixIcon: Icon(Icons.lock_outline),
                              ),
                              obscureText: true,
                            ),
                            3,
                          ),
                          const SizedBox(height: 32),
                          _buildAnimatedFormElement(
                            ElevatedButton(
                              onPressed: _signup,
                              child: const Text('Sign Up'),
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
                                  "Already have an account? ",
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                GestureDetector(
                                  onTap: () => context.go('/login'), // no extra here to skip logo slide
                                  child: Text(
                                    'Login',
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
