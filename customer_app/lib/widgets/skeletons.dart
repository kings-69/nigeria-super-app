import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? const Color(0xFF1A1A25) : const Color(0xFFE0E0E0);
    final highlightColor =
        isDark ? const Color(0xFF2A2A35) : const Color(0xFFF5F5F5);

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class HomeScreenSkeleton extends StatelessWidget {
  const HomeScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 120, height: 20, borderRadius: 8),
              SkeletonBox(width: 42, height: 42, borderRadius: 21),
            ],
          ),
          const SizedBox(height: 16),
          const SkeletonBox(
              width: double.infinity, height: 52, borderRadius: 50),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: List.generate(
                4,
                (index) => const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: SkeletonBox(width: 72, height: 36, borderRadius: 50),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SkeletonBox(
              width: double.infinity, height: 120, borderRadius: 20),
          const SizedBox(height: 16),
          const SkeletonBox(width: 100, height: 18, borderRadius: 8),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: List.generate(
                4,
                (index) => const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: SkeletonBox(width: 88, height: 96, borderRadius: 20),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SkeletonBox(
              width: double.infinity, height: 120, borderRadius: 20),
          const SizedBox(height: 12),
          const SkeletonBox(
              width: double.infinity, height: 56, borderRadius: 50),
        ],
      ),
    );
  }
}

class ActivityScreenSkeleton extends StatelessWidget {
  const ActivityScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.70);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(width: 140, height: 28, borderRadius: 8),
          const SizedBox(height: 8),
          const SkeletonBox(width: 200, height: 16, borderRadius: 8),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              itemBuilder: (_, __) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    SkeletonBox(width: 40, height: 40, borderRadius: 12),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 120, height: 14, borderRadius: 6),
                          SizedBox(height: 8),
                          SkeletonBox(width: 160, height: 12, borderRadius: 6),
                          SizedBox(height: 6),
                          SkeletonBox(width: 100, height: 12, borderRadius: 6),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    SkeletonBox(width: 60, height: 20, borderRadius: 8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileScreenSkeleton extends StatelessWidget {
  const ProfileScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 180, height: 28, borderRadius: 8),
                    SizedBox(height: 10),
                    SkeletonBox(width: 80, height: 16, borderRadius: 8),
                  ],
                ),
              ),
              SkeletonBox(width: 72, height: 72, borderRadius: 36),
            ],
          ),
          const SizedBox(height: 20),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.35,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: List.generate(
                4, (_) => const SkeletonBox(height: 80, borderRadius: 16)),
          ),
          const SizedBox(height: 16),
          const SkeletonBox(
              width: double.infinity, height: 80, borderRadius: 16),
          const SizedBox(height: 16),
          ...List.generate(
            5,
            (_) => const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: SkeletonBox(
                  width: double.infinity, height: 56, borderRadius: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class ServicesScreenSkeleton extends StatelessWidget {
  const ServicesScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(width: 120, height: 28, borderRadius: 8),
          const SizedBox(height: 8),
          const SkeletonBox(width: 200, height: 16, borderRadius: 8),
          const SizedBox(height: 20),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 1,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              physics: const NeverScrollableScrollPhysics(),
              children: List.generate(
                  6, (_) => const SkeletonBox(height: 130, borderRadius: 20)),
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationsScreenSkeleton extends StatelessWidget {
  const NotificationsScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        children: List.generate(
          5,
          (_) => const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                SkeletonBox(width: 48, height: 48, borderRadius: 12),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 140, height: 14, borderRadius: 6),
                      SizedBox(height: 6),
                      SkeletonBox(width: 200, height: 12, borderRadius: 6),
                      SizedBox(height: 4),
                      SkeletonBox(width: 80, height: 10, borderRadius: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsScreenSkeleton extends StatelessWidget {
  const SettingsScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(width: 120, height: 28, borderRadius: 8),
          const SizedBox(height: 20),
          const SkeletonBox(
              width: double.infinity, height: 60, borderRadius: 20),
          const SizedBox(height: 16),
          ...List.generate(
            3,
            (_) => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 80, height: 12, borderRadius: 6),
                SizedBox(height: 8),
                SkeletonBox(
                    width: double.infinity, height: 160, borderRadius: 20),
                SizedBox(height: 12),
              ],
            ),
          ),
        ],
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
