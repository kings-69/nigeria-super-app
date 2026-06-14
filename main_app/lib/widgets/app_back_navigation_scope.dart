import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/browser_back_navigation.dart'
    if (dart.library.html) '../utils/browser_back_navigation_web.dart';
import '../theme/app_theme.dart';

class AppBackNavigationScope extends StatefulWidget {
  final Widget child;

  const AppBackNavigationScope({super.key, required this.child});

  @override
  State<AppBackNavigationScope> createState() => _AppBackNavigationScopeState();
}

class _AppBackNavigationScopeState extends State<AppBackNavigationScope> {
  BrowserBackDisposer? _disposeBrowserBackHandler;
  bool _handlingBack = false;

  @override
  void initState() {
    super.initState();
    _disposeBrowserBackHandler = registerBrowserBackHandler(_handleBack);
  }

  @override
  void dispose() {
    _disposeBrowserBackHandler?.call();
    super.dispose();
  }

  Future<void> _handleBack() async {
    if (_handlingBack || !mounted) return;
    _handlingBack = true;
    try {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
        return;
      }

      final shouldExit = await _showExitDialog();
      if (shouldExit && mounted) {
        exitApplication();
      }
    } finally {
      _handlingBack = false;
    }
  }

  Future<bool> _showExitDialog() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final secondary = textColor.withValues(alpha: 0.62);
    final accent = AppTheme.amber;

    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1A1A25) : Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            title: Text(
              'Are you sure you want to exit?',
              style: GoogleFonts.plusJakartaSans(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: Text(
              'You can cancel to stay in RideApp.',
              style: GoogleFonts.plusJakartaSans(
                color: secondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.plusJakartaSans(
                    color: secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.black,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  'Exit',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: widget.child,
    );
  }
}
