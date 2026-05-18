import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class SkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  final BorderRadiusGeometry? borderRadius;
  final EdgeInsetsGeometry? margin;

  const SkeletonBox({
    super.key,
    required this.height,
    this.width,
    this.borderRadius,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF2A2D36) : const Color(0xFFE7EBF0);
    final highlightColor =
        isDark ? const Color(0xFF3A3F4B) : const Color(0xFFF4F7FA);

    return Container(
      margin: margin,
      child: Shimmer.fromColors(
        baseColor: baseColor,
        highlightColor: highlightColor,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: borderRadius ?? BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class SkeletonCircle extends StatelessWidget {
  final double size;

  const SkeletonCircle({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(
      height: size,
      width: size,
      borderRadius: BorderRadius.circular(size / 2),
    );
  }
}

class DashboardSkeleton extends StatelessWidget {
  final int cardCount;

  const DashboardSkeleton({super.key, this.cardCount = 4});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const SkeletonBox(height: 28, width: 220),
        const SizedBox(height: 8),
        const SkeletonBox(height: 14, width: 180),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final cardWidth = width >= 1100
                ? (width - 36) / 4
                : width >= 760
                    ? (width - 24) / 3
                    : width >= 520
                        ? (width - 12) / 2
                        : width;
            final itemWidth = width < 520 ? width : cardWidth;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: List.generate(
                cardCount,
                (_) => SizedBox(
                  width: itemWidth,
                  child: const _SkeletonStatCard(),
                ),
              ),
            );
          },
        ),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(height: 20, width: 180),
                SizedBox(height: 16),
                Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    _SkeletonRevenueBlock(),
                    _SkeletonRevenueBlock(),
                    _SkeletonRevenueBlock(),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const SkeletonBox(height: 20, width: 140),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            4,
            (_) => const SkeletonBox(height: 40, width: 128, borderRadius: BorderRadius.all(Radius.circular(20))),
          ),
        ),
      ],
    );
  }
}

class ListPageSkeleton extends StatelessWidget {
  final bool showSearchBar;
  final int itemCount;

  const ListPageSkeleton({
    super.key,
    this.showSearchBar = false,
    this.itemCount = 6,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        if (showSearchBar) ...[
          const SkeletonBox(height: 48, borderRadius: BorderRadius.all(Radius.circular(14))),
          const SizedBox(height: 12),
        ],
        ...List.generate(
          itemCount,
          (_) => const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: _SkeletonListCard(),
          ),
        ),
      ],
    );
  }
}

class GridPageSkeleton extends StatelessWidget {
  final int itemCount;

  const GridPageSkeleton({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (_, __) => const _SkeletonGridCard(),
    );
  }
}

class ReportsSkeleton extends StatelessWidget {
  const ReportsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const SkeletonBox(height: 24, width: 180),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 980 ? 3 : (width >= 640 ? 2 : 1);

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 3,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 140,
              ),
              itemBuilder: (_, __) => const _SkeletonStatCard(),
            );
          },
        ),
        const SizedBox(height: 24),
        const SkeletonBox(height: 20, width: 160),
        const SizedBox(height: 16),
        const SkeletonBox(height: 220, borderRadius: BorderRadius.all(Radius.circular(20))),
        const SizedBox(height: 24),
        ...List.generate(
          5,
          (_) => const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: SkeletonBox(height: 18),
          ),
        ),
      ],
    );
  }
}

class PlanSelectionSkeleton extends StatelessWidget {
  const PlanSelectionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const SkeletonBox(height: 28, width: 180),
        const SizedBox(height: 8),
        const SkeletonBox(height: 16, width: 140),
        const SizedBox(height: 24),
        ...List.generate(
          2,
          (_) => Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonBox(height: 28, width: 92, borderRadius: BorderRadius.all(Radius.circular(20))),
                  const SizedBox(height: 16),
                  const SkeletonBox(height: 34, width: 150),
                  const SizedBox(height: 16),
                  ...List.generate(
                    6,
                    (_) => const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          SkeletonCircle(size: 18),
                          SizedBox(width: 8),
                          Expanded(child: SkeletonBox(height: 14)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const SkeletonBox(height: 44, borderRadius: BorderRadius.all(Radius.circular(24))),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class FormPageSkeleton extends StatelessWidget {
  final int fieldCount;

  const FormPageSkeleton({super.key, this.fieldCount = 5});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...List.generate(
            fieldCount,
            (_) => const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: SkeletonBox(height: 56, borderRadius: BorderRadius.all(Radius.circular(14))),
            ),
          ),
          const SizedBox(height: 12),
          const SkeletonBox(height: 48, borderRadius: BorderRadius.all(Radius.circular(14))),
        ],
      ),
    );
  }
}

class _SkeletonStatCard extends StatelessWidget {
  const _SkeletonStatCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SkeletonBox(height: 40, width: 40, borderRadius: BorderRadius.all(Radius.circular(10))),
                SkeletonBox(height: 18, width: 18, borderRadius: BorderRadius.all(Radius.circular(8))),
              ],
            ),
            SizedBox(height: 18),
            SkeletonBox(height: 28, width: 52),
            SizedBox(height: 8),
            SkeletonBox(height: 14, width: 96),
          ],
        ),
      ),
    );
  }
}

class _SkeletonRevenueBlock extends StatelessWidget {
  const _SkeletonRevenueBlock();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(height: 22, width: 72),
        SizedBox(height: 6),
        SkeletonBox(height: 12, width: 64),
      ],
    );
  }
}

class _SkeletonListCard extends StatelessWidget {
  const _SkeletonListCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(14),
        child: Row(
          children: [
            SkeletonCircle(size: 44),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 16, width: 140),
                  SizedBox(height: 8),
                  SkeletonBox(height: 12),
                  SizedBox(height: 6),
                  SkeletonBox(height: 12, width: 110),
                ],
              ),
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SkeletonBox(height: 16, width: 64),
                SizedBox(height: 8),
                SkeletonBox(height: 22, width: 58, borderRadius: BorderRadius.all(Radius.circular(12))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonGridCard extends StatelessWidget {
  const _SkeletonGridCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SkeletonBox(height: 16, width: 84),
                SkeletonBox(height: 18, width: 18, borderRadius: BorderRadius.all(Radius.circular(8))),
              ],
            ),
            SizedBox(height: 8),
            SkeletonBox(height: 12, width: 110),
            SizedBox(height: 18),
            SkeletonBox(height: 22, width: 96),
            SizedBox(height: 8),
            SkeletonBox(height: 12, width: 72),
          ],
        ),
      ),
    );
  }
}