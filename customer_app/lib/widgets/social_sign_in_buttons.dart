import 'package:flutter/material.dart';

/// Reusable Google + Apple sign-in buttons.
/// [onGoogle] and [onApple] receive a loading setter so the parent can show a spinner.
class SocialSignInButtons extends StatefulWidget {
  final Future<void> Function() onGoogle;
  final Future<void> Function() onApple;
  const SocialSignInButtons(
      {super.key, required this.onGoogle, required this.onApple});
  @override
  State<SocialSignInButtons> createState() => _SocialSignInButtonsState();
}

class _SocialSignInButtonsState extends State<SocialSignInButtons> {
  bool _googleLoading = false;
  bool _appleLoading = false;

  Future<void> _tap(bool isGoogle) async {
    setState(() => isGoogle ? _googleLoading = true : _appleLoading = true);
    try {
      if (isGoogle) {
        await widget.onGoogle();
      } else {
        await widget.onApple();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign-in failed. Please try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(
            () => isGoogle ? _googleLoading = false : _appleLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(children: [
      Row(children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('or',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
        ),
        const Expanded(child: Divider()),
      ]),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: _googleLoading ? null : () => _tap(true),
        icon: _googleLoading
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('G',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFFEA4335))),
        label: const Text('Continue with Google'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _appleLoading ? null : () => _tap(false),
        icon: _appleLoading
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.apple, size: 20),
        label: const Text('Continue with Apple'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ]);
  }
}
