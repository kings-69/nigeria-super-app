import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Paystack inline checkout using public key only (no secret key in app).
/// Uses Paystack's official inline JS — safe for client-side use.
class PaystackCheckoutScreen extends StatefulWidget {
  final String publicKey;
  final String email;
  final int amountInKobo; // amount * 100
  final String reference;
  final void Function() onSuccess;
  final void Function() onClosed;

  const PaystackCheckoutScreen({
    super.key,
    required this.publicKey,
    required this.email,
    required this.amountInKobo,
    required this.reference,
    required this.onSuccess,
    required this.onClosed,
  });

  @override
  State<PaystackCheckoutScreen> createState() => _PaystackCheckoutScreenState();
}

class _PaystackCheckoutScreenState extends State<PaystackCheckoutScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'PaystackCallback',
        onMessageReceived: (message) {
          if (message.message == 'success') {
            widget.onSuccess();
            if (mounted) Navigator.pop(context);
          } else if (message.message == 'closed') {
            widget.onClosed();
            if (mounted) Navigator.pop(context);
          }
        },
      )
      ..loadHtmlString(_buildHtml());
  }

  String _buildHtml() => '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <script src="https://js.paystack.co/v1/inline.js"></script>
</head>
<body style="margin:0;background:#0D0D1A;">
<script>
  window.onload = function() {
    var handler = PaystackPop.setup({
      key: '${widget.publicKey}',
      email: '${widget.email}',
      amount: ${widget.amountInKobo},
      ref: '${widget.reference}',
      currency: 'NGN',
      callback: function(response) {
        PaystackCallback.postMessage('success');
      },
      onClose: function() {
        PaystackCallback.postMessage('closed');
      }
    });
    handler.openIframe();
  };
</script>
</body>
</html>
''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () {
                      widget.onClosed();
                      Navigator.pop(context);
                    },
                  ),
                  const Expanded(
                    child: Text(
                      'Payment',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(child: WebViewWidget(controller: _controller)),
          ],
        ),
      ),
    );
  }
}
