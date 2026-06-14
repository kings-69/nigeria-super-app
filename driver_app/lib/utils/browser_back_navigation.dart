import 'package:flutter/services.dart';

typedef BrowserBackDisposer = void Function();

BrowserBackDisposer registerBrowserBackHandler(Future<void> Function() onBack) {
  return () {};
}

void exitApplication() {
  SystemNavigator.pop();
}
