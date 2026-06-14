// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

typedef BrowserBackDisposer = void Function();

BrowserBackDisposer registerBrowserBackHandler(Future<void> Function() onBack) {
  html.window.history
      .pushState(null, html.document.title, html.window.location.href);
  StreamSubscription<html.PopStateEvent>? subscription;
  subscription = html.window.onPopState.listen((_) async {
    await onBack();
    html.window.history
        .pushState(null, html.document.title, html.window.location.href);
  });
  return () => subscription?.cancel();
}

void exitApplication() {
  html.window.close();
  if (html.window.closed != true) {
    html.window.history.back();
  }
}
