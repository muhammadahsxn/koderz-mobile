/// Pastel cards, white panels, tags, pills, number tiles and progress bars.
/// See css/components/cards.css and stats.css of the website.
library;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import '../config/tones.dart';
import 'app_icon.dart';

/// A pastel card: something at the top, and the title and the rest at the
/// bottom. With [progress] the darker part shows how much is done.
class ToneCard extends StatelessWidget {
  const ToneCard({
    super.key,
    required this.tone,
    required this.top,
    required this.bottom,
    this.middle = const [],
    this.progress,
    this.minHeight = 160,
    this.padding = 16,
    this.onTap,
  });

  final Tone tone;
  final List<Widget> top;
  final List<Widget> bottom;

  /// A title and description below the top, so that all cards have them at the
  /// same height.
  final List<Widget> middle;

  /// 0 to 100.
  final int? progress;
  final double minHeight;
  final double padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.normal);
    final part = (progress ?? 0) / 100;
    return Semantics(
      button: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: tone.color,
            borderRadius: radius,
            gradient: part > 0
                ? LinearGradient(
                    colors: [tone.deep, tone.deep, tone.color, tone.color],
                    stops: [0, part, part, 1],
                  )
                : null,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            hoverColor: onTap == null ? null : tone.deep.withValues(alpha: 0.6),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: minHeight,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: EdgeInsets.all(padding),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CardTop(children: top),
                        if (middle.isNotEmpty) const SizedBox(height: 32),
                        for (final child in middle) ...[
                          const SizedBox(height: 10),
                          child,
                        ],
                        const SizedBox(height: 10),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: bottom,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The first line of a card. A CardBadge goes to the right end.
class CardTop extends StatelessWidget {
  const CardTop({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: TextStyle(
      color: AppColors.ink,
      fontSize: 14,
      fontFamily: fontOf(FontWeight.w500),
      fontWeight: FontWeight.w500,
    ),
    child: Row(
      spacing: 12,
      children: [
        for (final child in children)
          child is Text ? Expanded(child: child) : child,
      ],
    ),
  );
}

/// White label on a card.
class CardBadge extends StatelessWidget {
  const CardBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) =>
      Tag(label, background: AppColors.white, color: AppColors.ink);
}

class Tag extends StatelessWidget {
  const Tag(
    this.label, {
    super.key,
    this.background = AppColors.sand,
    this.color = AppColors.text,
  });

  const Tag.success(String label, {Key? key})
    : this(
        label,
        key: key,
        background: AppColors.successSoft,
        color: AppColors.success,
      );

  final String label;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: ShapeDecoration(
      color: background,
      shape: const StadiumBorder(),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
    ),
  );
}

/// Green, yellow or red percentage.
class ScorePill extends StatelessWidget {
  const ScorePill(this.percent, {super.key});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final (background, color) = switch (percent) {
      >= 70 => (AppColors.successSoft, AppColors.success),
      >= 50 => (AppColors.warningSoft, AppColors.warning),
      _ => (AppColors.dangerSoft, AppColors.danger),
    };
    return Tag('$percent%', background: background, color: color);
  }
}

/// A button that stays chosen, with a round icon if it has one.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.icon,
  });

  final String label;
  final String? icon;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    return Semantics(
      button: true,
      selected: isActive,
      child: Material(
        color: isActive ? AppColors.ink : AppColors.sand,
        shape: const StadiumBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          hoverColor: isActive ? null : AppColors.sandDeep,
          child: Padding(
            padding: icon == null
                ? const EdgeInsets.symmetric(horizontal: 20, vertical: 12)
                : const EdgeInsets.fromLTRB(4, 4, 20, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                if (icon != null) RoundIcon(icon),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isActive ? AppColors.white : AppColors.ink,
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

/// White box with round corners.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = AppColors.white,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppRadius.normal),
    ),
    // For buttons and rows inside that show a hover colour.
    child: Material(color: Colors.transparent, child: child),
  );
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadius.normal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: text.displaySmall),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }
}

/// Tiles in two columns, with equally tall tiles in each row.
class TwoColumns extends StatelessWidget {
  const TwoColumns({super.key, required this.children, this.gap = 12});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    spacing: gap,
    children: [
      for (var i = 0; i < children.length; i += 2)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [
              Expanded(child: children[i]),
              Expanded(
                child: i + 1 < children.length
                    ? children[i + 1]
                    : const SizedBox(),
              ),
            ],
          ),
        ),
    ],
  );
}

class ProgressBar extends StatelessWidget {
  const ProgressBar(
    this.percent, {
    super.key,
    this.color = AppColors.lavenderDeep,
  });

  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    value: '$percent%',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 10,
        color: AppColors.sand,
        alignment: Alignment.centerLeft,
        child: AnimatedFractionallySizedBox(
          duration: const Duration(milliseconds: 300),
          widthFactor: percent.clamp(0, 100) / 100,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}

/// One line of a list of results, with something at the right end.
class ResultRow extends StatelessWidget {
  const ResultRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.isFirst = false,
  });

  final String title;
  final String subtitle;
  final Widget trailing;
  final bool isFirst;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      border: isFirst
          ? null
          : const Border(top: BorderSide(color: AppColors.sand)),
    ),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title.isNotEmpty)
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontFamily: fontOf(FontWeight.w600),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              Text(
                subtitle,
                style: title.isEmpty
                    ? null
                    : Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        trailing,
      ],
    ),
  );
}
