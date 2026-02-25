import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import '../../providers/auth_provider.dart';
import '../../utils/app_gradients.dart';
import '../../utils/responsive_helper.dart';
import '../../utils/design_tokens.dart';
import '../../widgets/modern_text_field.dart';
import '../../widgets/modern_button.dart';
import '../../widgets/particle_effect.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  late AnimationController _fadeController;
  late AnimationController _orbController;
  late AnimationController _logoController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _logoRotation;
  late Animation<double> _logoScale;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _orbController = AnimationController(
      duration: const Duration(seconds: 25),
      vsync: this,
    )..repeat();
    _logoController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _logoRotation = Tween<double>(
      begin: 0,
      end: 2 * 3.14159,
    ).animate(CurvedAnimation(parent: _logoController, curve: Curves.linear));

    _logoScale = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    _fadeController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fadeController.dispose();
    _orbController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      await authProvider.signIn(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (authProvider.isAuthenticated && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Text(
                  'Login successful!',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            backgroundColor: DesignTokens.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: DesignTokens.borderRadiusLg,
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Login failed: $e',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: DesignTokens.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: DesignTokens.borderRadiusLg,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isMobile = ResponsiveHelper.isMobile(context);

    return Scaffold(
      body: Stack(
        children: [
          // Base Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1A0B2E),
                  Color(0xFF2D1B69),
                  Color(0xFF1E0342),
                  Color(0xFF0D0221),
                ],
              ),
            ),
          ),

          // Animated Gradient Mesh Overlay
          const AnimatedGradientMesh(
            colors: [
              Color(0xFF6C63FF),
              Color(0xFFFF6B9D),
              Color(0xFF06B6D4),
              Color(0xFF10B981),
            ],
            duration: Duration(seconds: 15),
          ),

          // Particle Effect
          const ParticleEffect(
            particleCount: 80,
            particleColor: Colors.white,
            minSize: 1,
            maxSize: 4,
            duration: Duration(seconds: 30),
          ),

          // Enhanced Floating Orbs
          if (!isMobile)
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _orbController,
                builder: (context, child) {
                  final animValue = _orbController.value;
                  return Stack(
                    children: [
                      // Orb 1 - Top Right - Purple
                      Positioned(
                        top: size.height * 0.08 + (30 * animValue),
                        right: size.width * 0.08 - (40 * animValue),
                        child: RepaintBoundary(
                          child: Container(
                            width: 400,
                            height: 400,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFF8B5CF6).withOpacity(0.5),
                                  const Color(0xFF6C63FF).withOpacity(0.3),
                                  const Color(0xFF6C63FF).withOpacity(0.1),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Orb 2 - Bottom Left - Pink
                      Positioned(
                        bottom: size.height * 0.12 + (40 * animValue),
                        left: size.width * 0.05 + (30 * animValue),
                        child: RepaintBoundary(
                          child: Container(
                            width: 450,
                            height: 450,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFFFF6B9D).withOpacity(0.45),
                                  const Color(0xFFEC4899).withOpacity(0.25),
                                  const Color(0xFFEC4899).withOpacity(0.1),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Orb 3 - Center - Cyan
                      Positioned(
                        top: size.height * 0.35 - (35 * animValue),
                        left: size.width * 0.45 + (25 * animValue),
                        child: RepaintBoundary(
                          child: Container(
                            width: 350,
                            height: 350,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFF06B6D4).withOpacity(0.4),
                                  const Color(0xFF14B8A6).withOpacity(0.2),
                                  const Color(0xFF14B8A6).withOpacity(0.1),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Orb 4 - Top Center - Emerald
                      Positioned(
                        top: size.height * 0.15 + (20 * animValue),
                        left: size.width * 0.25 - (15 * animValue),
                        child: RepaintBoundary(
                          child: Container(
                            width: 300,
                            height: 300,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFF10B981).withOpacity(0.35),
                                  const Color(0xFF34D399).withOpacity(0.15),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

          // Main Content with Glassmorphism
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 20.0 : 32.0,
                  vertical: isMobile ? 24.0 : 48.0,
                ),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      children: [
                        // Premium Glass Card
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            isMobile ? 32 : 40,
                          ),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withOpacity(0.95),
                                    Colors.white.withOpacity(0.9),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  isMobile ? 32 : 40,
                                ),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: isMobile ? 50 : 70,
                                    offset: Offset(0, isMobile ? 25 : 35),
                                    spreadRadius: isMobile ? 8 : 12,
                                  ),
                                  BoxShadow(
                                    color: const Color(
                                      0xFF6C63FF,
                                    ).withOpacity(0.25),
                                    blurRadius: 40,
                                    offset: const Offset(0, 15),
                                  ),
                                  BoxShadow(
                                    color: const Color(
                                      0xFFFF6B9D,
                                    ).withOpacity(0.2),
                                    blurRadius: 30,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(isMobile ? 32.0 : 56.0),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    children: [
                                      // Animated Logo with Rotation and Glow
                                      AnimatedBuilder(
                                        animation: _logoController,
                                        builder: (context, child) {
                                          return Transform.scale(
                                            scale: _logoScale.value,
                                            child: Transform.rotate(
                                              angle: _logoRotation.value,
                                              child: Container(
                                                width: isMobile ? 90 : 110,
                                                height: isMobile ? 90 : 110,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  gradient: AppGradients
                                                      .modernPrimary,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: const Color(
                                                        0xFF6C63FF,
                                                      ).withOpacity(0.7),
                                                      blurRadius: isMobile
                                                          ? 40
                                                          : 50,
                                                      spreadRadius: isMobile
                                                          ? 8
                                                          : 12,
                                                    ),
                                                    BoxShadow(
                                                      color: const Color(
                                                        0xFFFF6B9D,
                                                      ).withOpacity(0.5),
                                                      blurRadius: 30,
                                                      spreadRadius: 5,
                                                    ),
                                                    BoxShadow(
                                                      color: const Color(
                                                        0xFF06B6D4,
                                                      ).withOpacity(0.3),
                                                      blurRadius: 20,
                                                      spreadRadius: 3,
                                                    ),
                                                  ],
                                                ),
                                                child: Icon(
                                                  Icons.auto_awesome_rounded,
                                                  size: isMobile ? 45 : 55,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),

                                      SizedBox(height: isMobile ? 32 : 40),

                                      // Title with Enhanced Gradient
                                      ShaderMask(
                                        shaderCallback: (bounds) =>
                                            const LinearGradient(
                                              colors: [
                                                Color(0xFF6C63FF),
                                                Color(0xFF8B5CF6),
                                                Color(0xFFFF6B9D),
                                              ],
                                            ).createShader(bounds),
                                        child: Text(
                                          'SV Incorporation',
                                          style: DesignTokens.displaySmall
                                              .copyWith(
                                                fontSize: isMobile ? 34 : 44,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                              ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),

                                      SizedBox(height: isMobile ? 10 : 12),

                                      // Premium Badge
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              const Color(
                                                0xFF6C63FF,
                                              ).withOpacity(0.15),
                                              const Color(
                                                0xFFFF6B9D,
                                              ).withOpacity(0.15),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            DesignTokens.radiusFull,
                                          ),
                                          border: Border.all(
                                            color: const Color(
                                              0xFF6C63FF,
                                            ).withOpacity(0.3),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Text(
                                          'CRM PLATFORM',
                                          style: DesignTokens.labelMedium
                                              .copyWith(
                                                color: const Color(0xFF6C63FF),
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 3,
                                              ),
                                        ),
                                      ),

                                      SizedBox(height: isMobile ? 14 : 18),

                                      Text(
                                        'Welcome back! Sign in to continue',
                                        style: DesignTokens.bodyMedium.copyWith(
                                          color: DesignTokens.gray600,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),

                                      SizedBox(height: isMobile ? 40 : 52),

                                      // Email Field
                                      ModernTextField(
                                        controller: _emailController,
                                        label: 'Email Address',
                                        hint: 'Enter your email',
                                        prefixIcon:
                                            Icons.alternate_email_rounded,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Please enter your email';
                                          }
                                          if (!value.contains('@')) {
                                            return 'Please enter a valid email';
                                          }
                                          return null;
                                        },
                                      ),

                                      SizedBox(height: isMobile ? 22 : 26),

                                      // Password Field
                                      ModernTextField(
                                        controller: _passwordController,
                                        label: 'Password',
                                        hint: 'Enter your password',
                                        prefixIcon: Icons.lock_outline_rounded,
                                        obscureText: _obscurePassword,
                                        suffixIcon: _obscurePassword
                                            ? Icons.visibility_rounded
                                            : Icons.visibility_off_rounded,
                                        onSuffixIconTap: () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Please enter your password';
                                          }
                                          if (value.length < 6) {
                                            return 'Password must be at least 6 characters';
                                          }
                                          return null;
                                        },
                                      ),

                                      SizedBox(height: isMobile ? 18 : 22),

                                      // Forgot Password
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton(
                                          onPressed: () {},
                                          style: TextButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          child: ShaderMask(
                                            shaderCallback: (bounds) =>
                                                AppGradients.modernPrimary
                                                    .createShader(bounds),
                                            child: Text(
                                              'Forgot Password?',
                                              style: DesignTokens.labelMedium
                                                  .copyWith(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),

                                      SizedBox(height: isMobile ? 32 : 40),

                                      // Sign In Button
                                      ModernButton(
                                        text: 'Sign In',
                                        onPressed: _isLoading ? null : _login,
                                        isLoading: _isLoading,
                                        fullWidth: true,
                                        size: isMobile
                                            ? ModernButtonSize.large
                                            : ModernButtonSize.large,
                                        icon: Icons.arrow_forward_rounded,
                                      ),

                                      SizedBox(height: isMobile ? 32 : 40),

                                      // Divider
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Container(
                                              height: 1.5,
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    Colors.transparent,
                                                    DesignTokens.gray300
                                                        .withOpacity(0.5),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: Text(
                                              'OR',
                                              style: DesignTokens.labelSmall
                                                  .copyWith(
                                                    color: DesignTokens.gray500,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 2.5,
                                                  ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              height: 1.5,
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    DesignTokens.gray300
                                                        .withOpacity(0.5),
                                                    Colors.transparent,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),

                                      SizedBox(height: isMobile ? 32 : 40),

                                      // Register Link
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Don\'t have an account? ',
                                            style: DesignTokens.bodyMedium
                                                .copyWith(
                                                  color: DesignTokens.gray600,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                          ),
                                          TextButton(
                                            onPressed: () {
                                              Navigator.of(
                                                context,
                                              ).pushNamed('/register');
                                            },
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            child: ShaderMask(
                                              shaderCallback: (bounds) =>
                                                  AppGradients.modernPrimary
                                                      .createShader(bounds),
                                              child: Text(
                                                'Register here',
                                                style: DesignTokens.bodyMedium
                                                    .copyWith(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: isMobile ? 32 : 40),

                        // Footer with Gradient
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: [
                              Colors.white.withOpacity(0.7),
                              Colors.white.withOpacity(0.5),
                            ],
                          ).createShader(bounds),
                          child: Text(
                            '© 2025 SV Incorporation. All rights reserved.',
                            style: DesignTokens.labelSmall.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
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
    );
  }
}
