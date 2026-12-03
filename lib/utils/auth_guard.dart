import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:samagrah/res/app_colors.dart';
import 'package:samagrah/routes/app_routes.dart';
import 'package:samagrah/utils/localStogare_service/auth_localStorage_service.dart';
import 'package:samagrah/views/after_login/profile/policy/policy_page.dart';

class AuthGuard {
  // ─── Token check ────────────────────────────────────────────────────────────

  /// Returns true when a valid (non-empty) auth token is stored locally.
  /// Does NOT make any network request.
  static Future<bool> isLoggedIn() async {
    final token = await AuthLocalstorageService.getToken();
    return token != null && token.trim().isNotEmpty;
  }

  /// Returns true when user is browsing as a guest (no token, but guest mode enabled).
  static Future<bool> isGuest() async {
    final loggedIn = await isLoggedIn();
    if (loggedIn) return false;
    return await AuthLocalstorageService.isGuestMode();
  }

  /// Enables guest mode and navigates directly to the home/browse screen.
  static Future<void> continueAsGuest(BuildContext context) async {
    final navigator = Navigator.of(context);
    await AuthLocalstorageService.setGuestMode(true);
    navigator.pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
  }

  // ─── Inline guard ────────────────────────────────────────────────────────────

  /// Runs [onAuthed] if the user is logged in.
  /// Otherwise shows the "Sign In Required" bottom sheet.
  ///
  /// [context]   — current BuildContext
  /// [onAuthed]  — callback to execute when authenticated
  /// [message]   — optional custom message shown in the bottom sheet
  static Future<void> run(
    BuildContext context, {
    required VoidCallback onAuthed,
    String? message,
  }) async {
    final loggedIn = await isLoggedIn();
    if (!context.mounted) return;

    if (loggedIn) {
      onAuthed();
    } else {
      _showSignInSheet(context, message: message);
    }
  }

  // ─── Bottom sheet ────────────────────────────────────────────────────────────

  static void _showSignInSheet(BuildContext context, {String? message}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _SignInRequiredSheet(message: message),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sign-In Required Bottom Sheet UI
// ─────────────────────────────────────────────────────────────────────────────

class _SignInRequiredSheet extends StatelessWidget {
  final String? message;
  const _SignInRequiredSheet({this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag handle ──────────────────────────────────────────────────
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // ── Icon ─────────────────────────────────────────────────────────
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.button.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_person_rounded,
              color: AppColors.button,
              size: 34,
            ),
          ),
          const SizedBox(height: 16),

          // ── Title ─────────────────────────────────────────────────────────
          const Text(
            'Sign In Required',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // ── Message ───────────────────────────────────────────────────────
          Text(
            message ??
                'Please sign in or create an account to continue with this action.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),

          // ── Sign In button ────────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.loginPage);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.button,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Sign In',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // ── Create Account button ─────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.register);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.button,
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: AppColors.button),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Create Account',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),

          const SizedBox(height: 6),

          // ── Continue browsing ─────────────────────────────────────────────
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Continue Browsing',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TermsAndPrivacyText extends StatelessWidget {
  final bool isAgreed;
  final ValueChanged<bool>? onChanged;

  const TermsAndPrivacyText({
    super.key,
    this.isAgreed = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: Checkbox(
              value: isAgreed,
              activeColor: AppColors.button,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              side: BorderSide(color: AppColors.grey700, width: 1.5),
              onChanged: onChanged == null
                  ? null
                  : (v) => onChanged!(v ?? false),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: RichText(
              textAlign: TextAlign.left,
              text: TextSpan(
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.grey700,
                  height: 1.45,
                ),
                children: [
                  const TextSpan(text: 'By continuing, you agree to our\n'),
                  TextSpan(
                    text: 'Terms & Conditions',
                    style: const TextStyle(
                      color: AppColors.button,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.button,
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PolicyPage(
                            title: 'Terms & Conditions',
                            isTerms: true,
                          ),
                        ),
                      ),
                  ),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy Policy',
                    style: const TextStyle(
                      color: AppColors.button,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.button,
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PolicyPage(
                            title: 'Privacy Policy',
                            isTerms: false,
                          ),
                        ),
                      ),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
