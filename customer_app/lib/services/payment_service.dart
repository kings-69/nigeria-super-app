import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../screens/payment/paystack_checkout_screen.dart';

class PaymentService {
  Future<bool> makePayment({
    required BuildContext context,
    required String email,
    required double amount,
    required String reference,
  }) async {
    if (amount <= 0 || amount > 1000000) {
      await LoggerService.warning('PaymentService', 'invalid_amount',
          extra: {'amount': amount}, appName: 'customer');
      return false;
    }
    bool success = false;
    try {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaystackCheckoutScreen(
            // SECURITY: Public key only — secret key must NEVER appear in Flutter code.
            // TODO: REMOVE PLACEHOLDER — replace AppKeys.paystackPublicKey with real key before launch.
            publicKey: AppKeys.paystackPublicKey,
            email: email,
            amountInKobo: (amount * 100).toInt(),
            reference: reference,
            onSuccess: () => success = true,
            onClosed: () => success = false,
          ),
        ),
      );
      if (!success) {
        await LoggerService.warning('PaymentService', 'payment_closed',
            extra: {'reference': reference}, appName: 'customer');
      }
    } catch (e, s) {
      await LoggerService.error('PaymentService', 'payment_failed',
          errorMessage: e.toString(),
          stackTrace: s,
          extra: {'reference': reference},
          appName: 'customer');
      // SECURITY: Never surface raw payment errors to the user.
    }
    return success;
  }

  /// Cryptographically random reference — never use predictable timestamps alone.
  String generateReference() {
    final rng = Random.secure();
    final rand =
        List.generate(12, (_) => rng.nextInt(16).toRadixString(16)).join();
    return 'ride_$rand';
  }
}
