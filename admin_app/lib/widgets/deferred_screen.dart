import 'package:flutter/material.dart';

class DeferredScreen extends StatelessWidget {
  final Future<void> Function() loadLibrary;
  final WidgetBuilder builder;
  final Widget? placeholder;

  const DeferredScreen({
    super.key,
    required this.loadLibrary,
    required this.builder,
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: loadLibrary(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return placeholder ?? const Scaffold(body: SizedBox.shrink());
        }
        return builder(context);
      },
    );
  }
}
