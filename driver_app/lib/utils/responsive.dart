import 'package:flutter/material.dart';

/// Wraps content in a centered ConstrainedBox for tablet/desktop support.
/// Use this as the body of any Scaffold that should not stretch beyond 600px.
Widget responsiveBody(Widget child) {
  return SafeArea(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child,
      ),
    ),
  );
}
