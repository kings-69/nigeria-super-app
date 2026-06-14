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
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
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

class DriverHomeScreenSkeleton extends StatelessWidget {
  const DriverHomeScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 16),
            Row(children: const [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    SkeletonBox(width: 80, height: 13, borderRadius: 6),
                    SizedBox(height: 6),
                    SkeletonBox(width: 140, height: 22, borderRadius: 8)
                  ])),
              SkeletonBox(width: 110, height: 36, borderRadius: 50),
              SizedBox(width: 10),
              SkeletonBox(width: 42, height: 42, borderRadius: 21),
            ]),
            const SizedBox(height: 16),
            const SkeletonBox(
                width: double.infinity, height: 160, borderRadius: 24),
            const SizedBox(height: 12),
            const SkeletonBox(
                width: double.infinity, height: 130, borderRadius: 20),
            const SizedBox(height: 12),
            Row(children: const [
              Expanded(
                  child: SkeletonBox(
                      width: double.infinity, height: 90, borderRadius: 16)),
              SizedBox(width: 10),
              Expanded(
                  child: SkeletonBox(
                      width: double.infinity, height: 90, borderRadius: 16)),
              SizedBox(width: 10),
              Expanded(
                  child: SkeletonBox(
                      width: double.infinity, height: 90, borderRadius: 16)),
            ]),
            const SizedBox(height: 12),
            const SkeletonBox(
                width: double.infinity, height: 100, borderRadius: 20),
          ]),
        ),
      );
}

class EarningsScreenSkeleton extends StatelessWidget {
  const EarningsScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 24),
            const SkeletonBox(width: 130, height: 28, borderRadius: 8),
            const SizedBox(height: 16),
            const SkeletonBox(
                width: double.infinity, height: 180, borderRadius: 24),
            const SizedBox(height: 16),
            const SkeletonRow(children: [
              SkeletonBox(width: 80, height: 36, borderRadius: 50),
              SkeletonBox(width: 80, height: 36, borderRadius: 50),
              SkeletonBox(width: 90, height: 36, borderRadius: 50)
            ]),
            const SizedBox(height: 16),
            const SkeletonBox(
                width: double.infinity, height: 100, borderRadius: 20),
            const SizedBox(height: 16),
            const SkeletonBox(width: 180, height: 18, borderRadius: 8),
            const SizedBox(height: 12),
            ...List.generate(
                4,
                (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      SkeletonBox(width: 40, height: 40, borderRadius: 12),
                      SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            SkeletonBox(
                                width: 160, height: 14, borderRadius: 6),
                            SizedBox(height: 6),
                            SkeletonBox(width: 100, height: 12, borderRadius: 6)
                          ])),
                      SkeletonBox(width: 70, height: 18, borderRadius: 8)
                    ]))),
          ]),
        ),
      );
}

class DriverHistoryScreenSkeleton extends StatelessWidget {
  const DriverHistoryScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 24),
            const SkeletonBox(width: 140, height: 28, borderRadius: 8),
            const SizedBox(height: 20),
            ...List.generate(
                5,
                (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: SkeletonBox(
                        width: double.infinity,
                        height: 110,
                        borderRadius: 16))),
          ]),
        ),
      );
}

class DriverSettingsScreenSkeleton extends StatelessWidget {
  const DriverSettingsScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 24),
            const SkeletonBox(width: 120, height: 28, borderRadius: 8),
            const SizedBox(height: 24),
            ...List.generate(
                4,
                (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 20),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 90, height: 12, borderRadius: 6),
                          SizedBox(height: 8),
                          SkeletonBox(
                              width: double.infinity,
                              height: 160,
                              borderRadius: 20)
                        ]))),
          ]),
        ),
      );
}
