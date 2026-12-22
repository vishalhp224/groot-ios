import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:groot/Login/LoginController.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';
import '../Api/LoginApi.dart';

class LoginMobileView extends StatefulWidget {
  const LoginMobileView({super.key});

  @override
  State<LoginMobileView> createState() => _LoginMobileViewState();
}

class _LoginMobileViewState extends State<LoginMobileView>
    with SingleTickerProviderStateMixin {
  late final LoginController controller;
  late final AnimationController _spinController;

  String? _emailError;
  String? _passwordError;
  bool _showPasswordRules = false;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<LoginController>()) {
      controller = Get.find<LoginController>();
    } else {
      controller = Get.put(LoginController(), permanent: true);
    }
    controller.isLoading = false;
    controller.isPasswordVisible = false;
    controller.passwordController.addListener(_onPasswordChanged);

    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _spinController.dispose();
    controller.passwordController.removeListener(_onPasswordChanged);
    super.dispose();
  }

  void _onPasswordChanged() {
    if (!mounted) return;
    setState(() {
      if (_passwordError != null) {
        _passwordError = _validatePassword(controller.passwordController.text);
      }
    });
  }

  // Password strength rules
  bool _hasMinLength(String p) => p.length >= 8;
  bool _hasUppercase(String p) => RegExp(r'[A-Z]').hasMatch(p);
  bool _hasLowercase(String p) => RegExp(r'[a-z]').hasMatch(p);
  bool _hasDigit(String p) => RegExp(r'[0-9]').hasMatch(p);
  bool _hasSpecialChar(String p) =>
      RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\\/~`]').hasMatch(p);

  int _passwordStrengthScore(String password) {
    if (password.isEmpty) return 0;
    int score = 0;
    if (_hasMinLength(password)) score++;
    if (_hasUppercase(password) && _hasLowercase(password)) score++;
    if (_hasDigit(password)) score++;
    if (_hasSpecialChar(password)) score++;
    return score;
  }

  String _strengthLabel(int score) {
    switch (score) {
      case 1:
        return 'Weak';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Strong';
      default:
        return '';
    }
  }

  Color _strengthColor(int score) {
    switch (score) {
      case 1:
        return Colors.redAccent;
      case 2:
        return Colors.orangeAccent;
      case 3:
        return Colors.lightBlueAccent;
      case 4:
        return const Color(0xFF10B981);
      default:
        return Colors.grey;
    }
  }

  String? _validateEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'Please enter your email address';
    }
    final emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String value) {
    if (value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!_hasUppercase(value)) {
      return 'Include at least 1 uppercase letter (A-Z)';
    }
    if (!_hasLowercase(value)) {
      return 'Include at least 1 lowercase letter (a-z)';
    }
    if (!_hasDigit(value)) {
      return 'Include at least 1 number (0-9)';
    }
    if (!_hasSpecialChar(value)) {
      return 'Include at least 1 special character (!@#\$%^&*)';
    }
    return null;
  }

  void _handleLogin() {
    FocusManager.instance.primaryFocus?.unfocus();
    final emailErr = _validateEmail(controller.emailController.text);
    final passErr = _validatePassword(controller.passwordController.text);

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
      if (passErr != null) _showPasswordRules = true;
    });

    if (emailErr != null || passErr != null) {
      HapticFeedback.mediumImpact();
      return;
    }

    HapticFeedback.lightImpact();
    userLogin(context, controller);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LoginController>(
      init: controller,
      global: false,
      builder: (controller) {
        return Stack(
          children: [
            Scaffold(
              backgroundColor: ColorCode.backgroundColor,
              resizeToAvoidBottomInset: true,
              body: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double maxWidth = constraints.maxWidth;
                    final double maxHeight = constraints.maxHeight;

                    final bool isWideShort =
                        maxWidth >= 640 && maxHeight < 580;
                    final bool isCompactHeight = maxHeight < 680;
                    final bool isTabletOrDesktop = maxWidth >= 600;

                    final double horizontalPadding = maxWidth < 360
                        ? 16
                        : isTabletOrDesktop
                        ? 32
                        : 24;
                    final double verticalPadding = isWideShort
                        ? 12
                        : isCompactHeight
                        ? 14
                        : 24;

                    if (isWideShort) {
                      return Center(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                            vertical: verticalPadding,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 900),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: _buildHeader(
                                    maxHeight: maxHeight,
                                    isCompact: true,
                                    isTabletOrDesktop: isTabletOrDesktop,
                                  ),
                                ),
                                const SizedBox(width: 32),
                                Expanded(
                                  flex: 5,
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints:
                                      const BoxConstraints(maxWidth: 420),
                                      child: _buildForm(
                                        controller: controller,
                                        isCompact: true,
                                        isLandscapeCompact: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    return Center(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                          vertical: verticalPadding,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth:
                            isTabletOrDesktop ? 420 : double.infinity,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeader(
                                maxHeight: maxHeight,
                                isCompact: isCompactHeight,
                                isTabletOrDesktop: isTabletOrDesktop,
                              ),
                              SizedBox(height: isCompactHeight ? 18 : 28),
                              _buildForm(
                                controller: controller,
                                isCompact: isCompactHeight,
                                isLandscapeCompact: false,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Animated Google-style loading overlay
            if (controller.isLoading)
              Positioned.fill(
                child: AbsorbPointer(
                  absorbing: true,
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.65),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1330),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4285F4)
                                  .withValues(alpha: 0.20),
                              blurRadius: 28,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 72,
                              height: 72,
                              child: AnimatedBuilder(
                                animation: _spinController,
                                builder: (context, child) {
                                  final double pulse = 0.92 +
                                      0.08 *
                                          math.sin(_spinController.value *
                                              2 *
                                              math.pi);
                                  return Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Transform.rotate(
                                        angle:
                                        _spinController.value * 2 * math.pi,
                                        child: CustomPaint(
                                          size: const Size(72, 72),
                                          painter: _GoogleRingPainter(),
                                        ),
                                      ),
                                      Transform.scale(
                                        scale: pulse,
                                        child: Container(
                                          width: 44,
                                          height: 44,
                                          padding: const EdgeInsets.all(8),
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Image.asset(
                                            'Assets/google.webp',
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Signing in...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Please wait a moment',
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                decoration: TextDecoration.none,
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
        );
      },
    );
  }

  Widget _buildHeader({
    required double maxHeight,
    required bool isCompact,
    required bool isTabletOrDesktop,
  }) {
    final double logoHeight =
    (maxHeight * (isCompact ? 0.13 : 0.16)).clamp(58.0, 140.0);
    final double logoWidth = (logoHeight * 1.22).clamp(72.0, 175.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'Assets/loginlogo.webp',
          width: logoWidth,
          height: logoHeight,
          fit: BoxFit.contain,
        ),
        SizedBox(height: isCompact ? 12 : 14),
        Text(
          'Welcome Back!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isCompact
                ? 24
                : isTabletOrDesktop
                ? 30
                : 26,
            fontWeight: FontWeight.bold,
            color: ColorCode.whiteColor,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Sign in to continue to your account',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isCompact ? 13 : 14,
            color: Colors.grey.shade400,
          ),
        ),
      ],
    );
  }

  Widget _buildForm({
    required LoginController controller,
    required bool isCompact,
    required bool isLandscapeCompact,
  }) {
    final double fieldVerticalPadding = isLandscapeCompact
        ? 12
        : isCompact
        ? 14
        : 16;
    final double buttonHeight = isLandscapeCompact
        ? 44
        : isCompact
        ? 48
        : 52;
    final double betweenFields = isLandscapeCompact
        ? 10
        : isCompact
        ? 14
        : 18;
    final double dividerSpacing = isLandscapeCompact
        ? 12
        : isCompact
        ? 16
        : 20;
    final double footerSpacing = isLandscapeCompact
        ? 12
        : isCompact
        ? 16
        : 24;

    final String currentPassword = controller.passwordController.text;
    final int strengthScore = _passwordStrengthScore(currentPassword);
    final Color strengthColor = _strengthColor(strengthScore);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Email Address',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ColorCode.whiteColor,
          ),
        ),
        SizedBox(height: isLandscapeCompact ? 4 : 6),
        TextField(
          controller: controller.emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          style: const TextStyle(color: ColorCode.whiteColor, fontSize: 15),
          onChanged: (val) {
            if (_emailError != null) {
              setState(() => _emailError = _validateEmail(val));
            }
          },
          decoration: InputDecoration(
            isDense: isCompact,
            hintText: 'Enter your email address',
            hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
            errorText: _emailError,
            prefixIcon: const Icon(
              Icons.email_outlined,
              color: ColorCode.white,
            ),
            filled: true,
            fillColor: ColorCode.darkNavy,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: fieldVerticalPadding,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
              BorderSide(color: Colors.white.withValues(alpha: 0.18)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
              BorderSide(color: Colors.white.withValues(alpha: 0.18)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF4285F4),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
        SizedBox(height: betweenFields),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Password',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ColorCode.whiteColor,
              ),
            ),
            if (currentPassword.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: strengthColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: strengthColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '${_strengthLabel(strengthScore)} Password',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: strengthColor,
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: isLandscapeCompact ? 4 : 6),
        Focus(
          onFocusChange: (hasFocus) {
            if (hasFocus && !_showPasswordRules) {
              setState(() => _showPasswordRules = true);
            }
          },
          child: TextField(
            controller: controller.passwordController,
            obscureText: !controller.isPasswordVisible,
            textInputAction: TextInputAction.done,
            style: const TextStyle(color: ColorCode.whiteColor, fontSize: 15),
            onSubmitted: (_) {
              if (!controller.isLoading) _handleLogin();
            },
            decoration: InputDecoration(
              isDense: isCompact,
              hintText: 'Enter your password',
              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              errorText: _passwordError,
              prefixIcon: const Icon(
                Icons.lock_outline,
                color: Colors.grey,
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  controller.isPasswordVisible = !controller.isPasswordVisible;
                  controller.update();
                },
                icon: Icon(
                  controller.isPasswordVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.grey,
                ),
              ),
              filled: true,
              fillColor: ColorCode.darkNavy,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: fieldVerticalPadding,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                BorderSide(color: Colors.white.withValues(alpha: 0.18)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                BorderSide(color: Colors.white.withValues(alpha: 0.18)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF4285F4),
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.redAccent),
              ),
            ),
          ),
        ),

        // Password Strength Meter & Rules Card
        if (_showPasswordRules || currentPassword.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: List.generate(4, (index) {
              final bool active = index < strengthScore;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 4,
                  margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: active
                        ? strengthColor
                        : Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: ColorCode.darkNavy.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _ruleChip('8+ chars', _hasMinLength(currentPassword)),
                _ruleChip('Uppercase', _hasUppercase(currentPassword)),
                _ruleChip('Lowercase', _hasLowercase(currentPassword)),
                _ruleChip('Number', _hasDigit(currentPassword)),
                _ruleChip('Symbol (!@#)', _hasSpecialChar(currentPassword)),
              ],
            ),
          ),
        ],

        SizedBox(height: isLandscapeCompact ? 6 : 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () {
              Get.toNamed(
                RouteInfo.forgot,
                parameters: {
                  "email": controller.emailController.text.trim(),
                },
              );
            },
            child: const Text(
              'Forgot Password?',
              style: TextStyle(
                color: Color(0xFF4285F4),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),
        SizedBox(height: isLandscapeCompact ? 8 : 14),
        SizedBox(
          height: buttonHeight,
          child: ElevatedButton(
            onPressed: controller.isLoading ? null : _handleLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4285F4),
              foregroundColor: Colors.white,
              disabledBackgroundColor:
              const Color(0xFF4285F4).withValues(alpha: 0.7),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Login',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        SizedBox(height: dividerSpacing),
        Row(
          children: [
            Expanded(
              child: Divider(color: Colors.white.withValues(alpha: 0.16)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'OR',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Divider(color: Colors.white.withValues(alpha: 0.16)),
            ),
          ],
        ),
        SizedBox(height: dividerSpacing),
        SizedBox(
          height: buttonHeight,
          child: OutlinedButton(
            onPressed: controller.isLoading
                ? null
                : () {
              FocusManager.instance.primaryFocus?.unfocus();
              controller.signInWithGoogle();
            },
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF3C4043),
              side: const BorderSide(color: Color(0xFFDADCE0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'Assets/google.webp',
                  width: 22,
                  height: 22,
                ),
                const SizedBox(width: 12),
                const Text(
                  'Continue with Google',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: footerSpacing),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              "Don't have an account? ",
              style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            ),
            GestureDetector(
              onTap: () {
                Get.toNamed(RouteInfo.register);
              },
              child: const Text(
                'Create New Account',
                style: TextStyle(
                  color: Color(0xFF4285F4),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _ruleChip(String label, bool passed) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          passed ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 13,
          color: passed ? const Color(0xFF10B981) : Colors.grey.shade500,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: passed ? FontWeight.w600 : FontWeight.w400,
            color: passed ? const Color(0xFF10B981) : Colors.grey.shade400,
          ),
        ),
      ],
    );
  }
}

class _GoogleRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    const double strokeWidth = 4.5;
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF4285F4), // Blue
          Color(0xFF34A853), // Green
          Color(0xFFFBBC05), // Yellow
          Color(0xFFEA4335), // Red
          Color(0xFF4285F4), // Wrap back to Blue
        ],
        stops: [0.0, 0.25, 0.5, 0.75, 1.0],
      ).createShader(rect);

    canvas.drawArc(
      rect.deflate(strokeWidth / 2),
      0,
      math.pi * 1.75,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}