import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../controllers/auth_controller.dart';

class LoginView extends GetView<AuthController> {
  const LoginView({Key? key}) : super(key: key);

  Future<void> _openExternalLink(String url) async {
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      Get.snackbar('Links', 'Could not open the link right now.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final logoHeight = constraints.maxHeight > 820 ? 360.0 : 300.0;
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Column(
                          children: [
                            // Container(
                            //   padding: const EdgeInsets.symmetric(
                            //     horizontal: 34,
                            //     vertical: 16,
                            //   ),
                            //   decoration: BoxDecoration(
                            //     color: colors.primary,
                            //     borderRadius: BorderRadius.circular(999),
                            //     border: Border.all(
                            //       color: Colors.white.withValues(alpha: 0.92),
                            //       width: 2,
                            //     ),
                            //   ),
                            //   child: Text(
                            //     'IMHealthee',
                            //     style: textTheme.titleLarge?.copyWith(
                            //       color: Colors.white,
                            //       fontWeight: FontWeight.w500,
                            //       letterSpacing: 0.3,
                            //     ),
                            //   ),
                            // ),
                            const SizedBox(height: 48),
                            Center(
                              child: Image.asset(
                                'lib/assets/imhlogo.png',
                                height: logoHeight,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 48),
                            Obx(() {
                              if (!controller.appleSignInAvailable.value) {
                                return const SizedBox.shrink();
                              }
                              return _SocialAuthButton(
                                label: 'Sign in with Apple',
                                icon: Icons.apple_rounded,
                                onTap: controller.isLoading.value
                                    ? null
                                    : controller.signInWithApple,
                              );
                            }),
                            const SizedBox(height: 18),
                            Obx(
                              () => _SocialAuthButton(
                                label: 'Sign in with Google',
                                icon: Icons.g_mobiledata_rounded,
                                onTap: controller.isLoading.value
                                    ? null
                                    : controller.signInWithGoogle,
                              ),
                            ),
                            const SizedBox(height: 26),
                            Text(
                              'By Bits O\'Clock',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                  color:
                                      colors.onSurface.withValues(alpha: 0.82),
                                  fontWeight: FontWeight.w600),
                            ),
                            Text.rich(
                              TextSpan(
                                style: textTheme.bodyMedium?.copyWith(
                                  color:
                                      colors.onSurface.withValues(alpha: 0.82),
                                  height: 1.45,
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'By continuing, you agree to our ',
                                  ),
                                  TextSpan(
                                    text: 'Terms',
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () => _openExternalLink(
                                            AppConfig.termsOfUseUrl,
                                          ),
                                    style: TextStyle(
                                      decoration: TextDecoration.underline,
                                      fontWeight: FontWeight.w700,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  const TextSpan(text: ' & '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () => _openExternalLink(
                                            AppConfig.privacyPolicyUrl,
                                          ),
                                    style: TextStyle(
                                      decoration: TextDecoration.underline,
                                      fontWeight: FontWeight.w700,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  const TextSpan(text: '.'),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SocialAuthButton extends StatelessWidget {
  const _SocialAuthButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isEnabled = onTap != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: isEnabled ? 1 : 0.6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.84),
                width: 1.6,
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Icon(
                    icon,
                    color: colors.primary,
                    size: icon == Icons.g_mobiledata_rounded ? 30 : 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: colors.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
