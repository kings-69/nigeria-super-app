import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  const SkeletonBox(
      {super.key, this.width, required this.height, this.borderRadius = 12});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF1A1A25) : const Color(0xFFE0E0E0),
      highlightColor:
          isDark ? const Color(0xFF2A2A38) : const Color(0xFFF5F5F5),
      child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A1A25) : const Color(0xFFE0E0E0),
              borderRadius: BorderRadius.circular(borderRadius))),
    );
  }
}

class SkeletonRow extends StatelessWidget {
  final List<Widget> children;
  const SkeletonRow({super.key, required this.children});
  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      spaced.add(children[i]);
      if (i < children.length - 1) spaced.add(const SizedBox(width: 10));
    }
    return Row(children: spaced);
  }
}

class SplashSkeleton extends StatelessWidget {
  const SplashSkeleton({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
      backgroundColor: Color(0xFF0A0A0F),
      body: Center(
          child: CircularProgressIndicator(
              color: Color(0xFFF5A623), strokeWidth: 2)));
}

class RoleSelectionSkeleton extends StatelessWidget {
  const RoleSelectionSkeleton({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                SkeletonBox(width: 100, height: 16, borderRadius: 6),
                SizedBox(height: 12),
                SkeletonBox(width: 220, height: 36, borderRadius: 10),
                SizedBox(height: 48),
                Row(children: [
                  Expanded(
                      child: SkeletonBox(
                          width: double.infinity,
                          height: 180,
                          borderRadius: 24)),
                  SizedBox(width: 12),
                  Expanded(
                      child: SkeletonBox(
                          width: double.infinity,
                          height: 180,
                          borderRadius: 24))
                ]),
                SizedBox(height: 32),
                SkeletonBox(
                    width: double.infinity, height: 56, borderRadius: 50)
              ])));
}

class AuthScreenSkeleton extends StatelessWidget {
  const AuthScreenSkeleton({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                SizedBox(height: 24),
                SkeletonBox(width: 200, height: 28, borderRadius: 8),
                SizedBox(height: 8),
                SkeletonBox(width: 260, height: 16, borderRadius: 6),
                SizedBox(height: 40),
                SkeletonBox(
                    width: double.infinity, height: 54, borderRadius: 50),
                SizedBox(height: 12),
                SkeletonBox(
                    width: double.infinity, height: 54, borderRadius: 50),
                SizedBox(height: 20),
                SkeletonBox(width: double.infinity, height: 1, borderRadius: 1),
                SizedBox(height: 20),
                SkeletonBox(
                    width: double.infinity, height: 54, borderRadius: 50),
                SizedBox(height: 12),
                SkeletonBox(
                    width: double.infinity, height: 54, borderRadius: 50)
              ])));
}
