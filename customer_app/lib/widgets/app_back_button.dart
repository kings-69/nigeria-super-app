import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Color? color;
  final Color? backgroundColor;
  final double size;

  const AppBackButton({
    super.key,
    this.onPressed,
    this.color,
    this.backgroundColor,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = color ?? (isDark ? Colors.white : const Color(0xFF0A0A0F));
    final bg = backgroundColor ?? (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06));
    final border = isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.12);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(size / 2),
        onTap: onPressed ?? () => _handleBack(context),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: border),
          ),
          child: Icon(Icons.arrow_back_ios_new_rounded,
              color: iconColor, size: 18),
        ),
      ),
    );
  }

  static void _handleBack(BuildContext context) {
    // GoRouter.of(context).canPop() checks the router stack directly,
    // bypassing any PopScope wrappers that would cause canPop() to lie.
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      // Fallback for screens pushed imperatively via Navigator.push()
      Navigator.of(context, rootNavigator: false).pop();
    }
  }
}
