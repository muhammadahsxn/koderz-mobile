/// Content that can be wider than the screen. It scrolls with a finger, and in
/// Chrome also by dragging with the mouse, which Flutter doesn't do by itself.
library;

import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';

class SidewaysScroll extends StatefulWidget {
  const SidewaysScroll({
    super.key,
    required this.child,
    this.padding,
    this.showBar = false,
  });

  final Widget child;
  final EdgeInsets? padding;

  /// Shows a scroll bar below the content, when it doesn't fit.
  final bool showBar;

  @override
  State<SidewaysScroll> createState() => _SidewaysScrollState();
}

class _SidewaysScrollState extends State<SidewaysScroll> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(
      scrollbars: false,
      dragDevices: PointerDeviceKind.values.toSet(),
    ),
    child: RawScrollbar(
      controller: _controller,
      thumbVisibility: widget.showBar,
      thickness: widget.showBar ? 4 : 0,
      thumbColor: AppColors.muted,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: widget.padding,
        child: widget.child,
      ),
    ),
  );
}
