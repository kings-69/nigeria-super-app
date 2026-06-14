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

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
      child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 24),
            const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkeletonBox(width: 150, height: 28, borderRadius: 8),
                  SkeletonBox(width: 40, height: 40, borderRadius: 20)
                ]),
            const SizedBox(height: 24),
            GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.4,
                physics: const NeverScrollableScrollPhysics(),
                children: List.generate(
                    4,
                    (_) => const SkeletonBox(
                        width: double.infinity,
                        height: 100,
                        borderRadius: 16))),
            const SizedBox(height: 20),
            const SkeletonBox(width: 160, height: 20, borderRadius: 8),
            const SizedBox(height: 12),
            ...List.generate(
                4,
                (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: SkeletonBox(
                        width: double.infinity, height: 70, borderRadius: 14)))
          ])));
}

class DriverListSkeleton extends StatelessWidget {
  const DriverListSkeleton({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 24),
            const SkeletonBox(width: 180, height: 28, borderRadius: 8),
            const SizedBox(height: 20),
            ...List.generate(
                6,
                (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      SkeletonBox(width: 50, height: 50, borderRadius: 25),
                      SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            SkeletonBox(
                                width: 130, height: 16, borderRadius: 6),
                            SizedBox(height: 6),
                            SkeletonBox(width: 180, height: 13, borderRadius: 6)
                          ])),
                      SkeletonBox(width: 80, height: 30, borderRadius: 50)
                    ])))
          ])));
}
