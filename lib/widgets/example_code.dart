/// Dark box with code that can't be changed.
library;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';

class ExampleCode extends StatelessWidget {
  const ExampleCode(this.code, {super.key, this.padding = 20, this.radius = 0});

  final String code;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: AppColors.codeBackground,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.all(padding),
      child: SelectableText(code, style: codeStyle(height: 1.65)),
    ),
  );
}

/// Folding box for hints and help (css/components/disclosure.css).
class Disclosure extends StatefulWidget {
  const Disclosure({
    super.key,
    required this.title,
    required this.child,
    this.isOpen = false,
    this.boxed = true,
  });

  final Widget title;
  final Widget child;
  final bool isOpen;

  /// False leaves out the sand-coloured box.
  final bool boxed;

  @override
  State<Disclosure> createState() => _DisclosureState();
}

class _DisclosureState extends State<Disclosure> {
  late bool _isOpen = widget.isOpen;

  @override
  Widget build(BuildContext context) {
    final padding = widget.boxed
        ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
        : const EdgeInsets.symmetric(horizontal: 4, vertical: 8);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: widget.boxed ? AppColors.sand : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.small),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: _isOpen,
              child: InkWell(
                onTap: () => setState(() => _isOpen = !_isOpen),
                child: Padding(
                  padding: padding,
                  child: DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.titleSmall,
                    child: Row(
                      spacing: 8,
                      children: [
                        AnimatedRotation(
                          turns: _isOpen ? 0.25 : 0,
                          duration: const Duration(milliseconds: 150),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            size: 15,
                            color: AppColors.ink,
                          ),
                        ),
                        Expanded(child: widget.title),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_isOpen)
              Padding(
                padding: widget.boxed
                    ? const EdgeInsets.fromLTRB(16, 0, 16, 12)
                    : EdgeInsets.zero,
                child: widget.child,
              ),
          ],
        ),
      ),
    );
  }
}
