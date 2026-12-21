/// Grey shapes while a page loads, see js/skeleton.js of the website.
library;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import 'cards.dart';

/// Makes the shapes inside it fade in and out.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.children});

  final List<Widget> children;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    lowerBound: 0.45,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _pulse,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widget.children,
    ),
  );
}

/// A grey line. [width] is a part of the space, 0 to 1.
class Bone extends StatelessWidget {
  const Bone(this.width, {super.key, this.height = 14, this.radius = 99});

  const Bone.block(double height, {Key? key})
    : this(1, key: key, height: height, radius: AppRadius.normal);

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: width,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.sandDeep,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    ),
  );
}

class BoneCircle extends StatelessWidget {
  const BoneCircle({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: AppColors.sandDeep,
      shape: BoxShape.circle,
    ),
  );
}

class BoneCard extends StatelessWidget {
  const BoneCard({super.key, this.height = 160});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(AppRadius.normal),
    ),
    child: Column(
      children: [
        const BoneRow(),
        if (height >= 150) ...const [
          Spacer(),
          Bone(0.7, height: 24),
          Bone(0.35, height: 12),
        ],
      ],
    ),
  );
}

/// A circle with a line next to it.
class BoneRow extends StatelessWidget {
  const BoneRow({super.key, this.width = 0.5});

  final double width;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      spacing: 14,
      children: [
        const BoneCircle(size: 36),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Bone(width),
          ),
        ),
      ],
    ),
  );
}

/// A heading with some cards under it, for the pages with a list.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.cards = 3, this.cardHeight = 290});

  final int cards;
  final double cardHeight;

  @override
  Widget build(BuildContext context) => Skeleton(
    children: [
      const Bone(0.8, height: 34),
      const Bone(1),
      const SizedBox(height: 16),
      for (var i = 0; i < cards; i++) BoneCard(height: cardHeight),
    ],
  );
}

class TextSkeleton extends StatelessWidget {
  const TextSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Skeleton(
    children: [
      Bone(0.6),
      Bone(0.3),
      Bone(0.75, height: 34),
      Bone(0.96),
      Bone(1),
      Bone(0.88),
      Bone(0.62),
      Bone(1),
      Bone(0.9),
      Bone.block(320),
    ],
  );
}

class RowsSkeleton extends StatelessWidget {
  const RowsSkeleton({super.key, this.rows = 7});

  final int rows;

  @override
  Widget build(BuildContext context) => Skeleton(
    children: [
      const Bone(0.4),
      const BoneCard(height: 230),
      Panel(
        child: Column(
          children: [
            for (var i = 0; i < rows; i++)
              BoneRow(width: const [0.6, 0.8, 0.5][i % 3]),
          ],
        ),
      ),
    ],
  );
}
