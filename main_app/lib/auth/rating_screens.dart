import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/app_colors.dart';
import '../shared/star_rating_widget.dart';
import '../shared/logger_service.dart';
import '../widgets/app_back_button.dart';

// ─── CUSTOMER RATES DRIVER ────────────────────────────────────
class RateDriverScreen extends StatefulWidget {
  final String rideId;
  final String driverId;
  final String driverName;
  const RateDriverScreen(
      {super.key,
      required this.rideId,
      required this.driverId,
      required this.driverName});
  @override
  State<RateDriverScreen> createState() => _RateDriverScreenState();
}

class _RateDriverScreenState extends State<RateDriverScreen> {
  int _overall = 0;
  int _friendliness = 0;
  int _punctuality = 0;
  int _cleanliness = 0;
  final _commentCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_overall == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a rating')));
      return;
    }
    setState(() => _isLoading = true);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    try {
      final batch = FirebaseFirestore.instance.batch();
      // Save rating
      final ratingRef = FirebaseFirestore.instance
          .collection('drivers')
          .doc(widget.driverId)
          .collection('ratings')
          .doc();
      batch.set(ratingRef, {
        'rideId': widget.rideId,
        'ratedBy': uid,
        'overall': _overall,
        'friendliness': _friendliness,
        'punctuality': _punctuality,
        'cleanliness': _cleanliness,
        'comment': _commentCtrl.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      // Update average rating on driver doc
      final ratingsSnap = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(widget.driverId)
          .collection('ratings')
          .get();
      final allRatings = [
        ...ratingsSnap.docs.map((d) => (d.data()['overall'] as int? ?? 0)),
        _overall
      ];
      final avg = allRatings.reduce((a, b) => a + b) / allRatings.length;
      batch.update(
          FirebaseFirestore.instance.collection('drivers').doc(widget.driverId),
          {'averageRating': avg});
      // Also update users collection
      batch.update(
          FirebaseFirestore.instance.collection('users').doc(widget.driverId),
          {'averageRating': avg});
      await batch.commit();
      await LoggerService.info('RateDriver', 'driver_rated', userId: uid,
          appName: 'main');
      if (mounted) context.go('/customer-home');
    } catch (e, s) {
      await LoggerService.error('RateDriver', 'rating_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          backgroundColor: AppColors.background,
          leading: const AppBackButton(fallbackRoute: '/customer-home'),
          title: const Text('Rate Your Driver')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle),
                    child: Center(
                        child: Text(
                            widget.driverName.isNotEmpty
                                ? widget.driverName[0].toUpperCase()
                                : 'D',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 28,
                                fontWeight: FontWeight.bold))),
                  ),
                  const SizedBox(height: 12),
                  Text('How was your ride with ${widget.driverName}?',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  StarRatingWidget(
                      onRatingChanged: (r) => setState(() => _overall = r),
                      size: 40),
                  const SizedBox(height: 24),
                  _CategoryRating(
                      'Friendliness', (r) => setState(() => _friendliness = r)),
                  const SizedBox(height: 12),
                  _CategoryRating(
                      'Punctuality', (r) => setState(() => _punctuality = r)),
                  const SizedBox(height: 12),
                  _CategoryRating(
                      'Cleanliness', (r) => setState(() => _cleanliness = r)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _commentCtrl,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                        hintText: 'Leave a comment (optional)',
                        hintStyle: TextStyle(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Submit Rating'),
                  ),
                  TextButton(
                    onPressed: () => context.go('/customer-home'),
                    child: const Text('Skip',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryRating extends StatefulWidget {
  final String label;
  final void Function(int) onChanged;
  const _CategoryRating(this.label, this.onChanged);
  @override
  State<_CategoryRating> createState() => _CategoryRatingState();
}

class _CategoryRatingState extends State<_CategoryRating> {
  int _rating = 0;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(widget.label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 14)),
          StarRatingWidget(
              initialRating: _rating,
              size: 24,
              onRatingChanged: (r) {
                setState(() => _rating = r);
                widget.onChanged(r);
              }),
        ],
      );
}

// ─── DRIVER RATES CUSTOMER ────────────────────────────────────
class RateCustomerScreen extends StatefulWidget {
  final String rideId;
  final String customerId;
  final String customerName;
  const RateCustomerScreen(
      {super.key,
      required this.rideId,
      required this.customerId,
      required this.customerName});
  @override
  State<RateCustomerScreen> createState() => _RateCustomerScreenState();
}

class _RateCustomerScreenState extends State<RateCustomerScreen> {
  int _rating = 0;
  bool _isLoading = false;

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a rating')));
      return;
    }
    setState(() => _isLoading = true);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    try {
      final batch = FirebaseFirestore.instance.batch();
      final ratingRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.customerId)
          .collection('ratings')
          .doc();
      batch.set(ratingRef, {
        'rideId': widget.rideId,
        'ratedBy': uid,
        'stars': _rating,
        'createdAt': FieldValue.serverTimestamp(),
      });
      // Update average
      final ratingsSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.customerId)
          .collection('ratings')
          .get();
      final allRatings = [
        ...ratingsSnap.docs.map((d) => (d.data()['stars'] as int? ?? 0)),
        _rating
      ];
      final avg = allRatings.reduce((a, b) => a + b) / allRatings.length;
      batch.update(
          FirebaseFirestore.instance.collection('users').doc(widget.customerId),
          {'averageRating': avg});
      await batch.commit();
      if (mounted) context.go('/driver-home');
    } catch (e, s) {
      await LoggerService.error('RateCustomer', 'rating_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          backgroundColor: AppColors.background,
          leading: const AppBackButton(fallbackRoute: '/driver-home'),
          title: const Text('Rate Passenger')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('How was ${widget.customerName}?',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 32),
                  StarRatingWidget(
                      size: 48,
                      onRatingChanged: (r) => setState(() => _rating = r)),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Submit',
                            style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold)),
                  ),
                  TextButton(
                    onPressed: () => context.go('/driver-home'),
                    child: const Text('Skip',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
