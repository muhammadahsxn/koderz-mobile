/// Short message above the bottom bar. It stays when another screen opens.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import '../navigation.dart';

OverlayEntry? _current;
Timer? _timer;

void showToast(String message, {bool isError = false}) {
  final overlay = navigatorKey.currentState?.overlay;
  if (overlay == null) return;

  _timer?.cancel();
  _current?.remove();
  final entry = OverlayEntry(
    builder: (context) => Positioned(
      left: 20,
      right: 20,
      bottom: 90,
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder(
            key: ValueKey(message),
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 200),
            builder: (_, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: child,
              ),
            ),
            child: Semantics(
              liveRegion: true,
              child: Material(
                color: isError ? AppColors.danger : AppColors.ink,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: AppColors.white,
                      fontFamily: fontOf(FontWeight.w600),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  _current = entry;
  overlay.insert(entry);
  _timer = Timer(const Duration(milliseconds: 3500), () {
    entry.remove();
    if (_current == entry) _current = null;
  });
}
