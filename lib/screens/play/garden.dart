/// Draws Beeline and plays the steps of a program. The same picture as
/// pages/play/garden.js of the website.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../models/practice.dart';
import '../../utils/game_runner.dart';

const _petalColors = [Color(0xFFF0A0AB), Color(0xFFB4ABFB), Color(0xFFF7BD7C)];
const _honey = Color(0xFFFFC94D);
const _dark = Color(0xFF2A2433);

class _Flower {
  _Flower(this.x, this.y, this.need) : left = need;

  final int x;
  final int y;
  final int need;
  int left;
  double bloom = 0;
}

class _Spark {
  _Spark(this.at, this.speed, this.color);

  Offset at;
  Offset speed;
  final Color color;
  double life = 1;
}

class _Animation {
  _Animation(this.duration, this.update);

  final double duration;
  final void Function(double progress) update;
  final done = Completer<bool>();
  double? began;
}

/// The garden that is shown, with the bee and what moves in it.
class Garden extends ChangeNotifier {
  Garden({required this.beep});

  /// Plays a sound of this pitch, for this many seconds.
  final void Function(double frequency, [double length]) beep;

  /// For people who turned animations off on their device.
  bool reducedMotion = false;

  final _random = Random();
  List<String> _map = const ['.'];
  List<_Flower> _flowers = [];
  List<Offset> _trail = [];
  List<_Spark> _sparks = [];
  Offset _bee = Offset.zero;
  double _angle = 0;
  Offset _hop = Offset.zero;

  double _time = 0; // in ms
  int _run = 0; // changes whenever a run is cancelled
  _Animation? _animation;

  int get columns => _map.first.length;
  int get rows => _map.length;

  /// Cancels the program that is playing. Returns the id of the new run.
  int newRun() {
    _animation?.done.complete(false);
    _animation = null;
    return ++_run;
  }

  bool isCurrentRun(int id) => id == _run;

  /// Puts the bee at the start of one garden of a level.
  void show(GameLevel level, int index) {
    _map = level.maps[index];
    _bee = Offset(level.startX.toDouble(), level.startY.toDouble());
    _angle = (level.direction - 1) * pi / 2;
    _hop = Offset.zero;
    _trail = [_bee];
    _sparks = [];
    _flowers = [
      for (final (y, row) in _map.indexed)
        for (final (x, tile) in row.split('').indexed)
          if (RegExp('[1-9]').hasMatch(tile)) _Flower(x, y, int.parse(tile)),
    ];
    notifyListeners();
  }

  /// Called for every frame.
  void tick(Duration elapsed) {
    _time = elapsed.inMicroseconds / 1000;
    final animation = _animation;
    if (animation != null) {
      final began = animation.began ??= _time;
      final progress = min(1.0, (_time - began) / animation.duration);
      animation.update(progress * (2 - progress));
      if (progress == 1) {
        _animation = null;
        animation.done.complete(true);
      }
    }
    for (final flower in _flowers) {
      final target = flower.left > 0
          ? (1 - flower.left / flower.need) * 0.5
          : 1.0;
      flower.bloom += (target - flower.bloom) * 0.15;
    }
    for (final spark in _sparks) {
      spark.at += spark.speed;
      spark.speed += const Offset(0, 0.0016);
      spark.life -= 0.022;
    }
    _sparks.removeWhere((spark) => spark.life <= 0);
    notifyListeners();
  }

  /// Calls [update] with 0 to 1 for [duration] ms. False when cancelled.
  Future<bool> animate(
    double duration,
    int run, [
    void Function(double progress)? update,
  ]) {
    if (!isCurrentRun(run)) return Future.value(false);
    return (_animation = _Animation(duration, update ?? (_) {})).done.future;
  }

  /// False when cancelled.
  Future<bool> play(List<BeeStep> steps, int run) async {
    // Long programs play faster, so nobody waits for half a minute
    final pace = (9000 / max(steps.length, 1)).clamp(60.0, 260.0);

    for (final step in steps) {
      final from = _bee;
      final angle = _angle;
      final to = Offset(step.x.toDouble(), step.y.toDouble());
      final bool isAlive;
      switch (step.type) {
        case StepType.move:
          _trail.add(from);
          isAlive = await animate(pace, run, (t) {
            _bee = Offset.lerp(from, to, t)!;
            _trail.last = _bee;
          });
        case StepType.turn:
          isAlive = await animate(
            pace * 0.8,
            run,
            (t) => _angle = angle + step.turnBy * t * pi / 2,
          );
        case StepType.pollinate:
          _flowers
              .firstWhere((flower) => flower.x == step.x && flower.y == step.y)
              .left = step
              .flowerNeeds;
          beep(step.flowerNeeds > 0 ? 440 : 660);
          _burst(to, step.flowerNeeds > 0 ? 4 : 12);
          isAlive = await animate(
            pace,
            run,
            (t) => _hop = Offset(0, -sin(t * pi) * 0.16),
          );
        case StepType.bump:
          beep(150, 0.2);
          isAlive = await animate(
            320,
            run,
            (t) => _hop = Offset(cos(angle), sin(angle)) * 0.22 * sin(t * pi),
          );
        case StepType.miss:
          beep(150, 0.2);
          isAlive = await animate(
            320,
            run,
            (t) => _hop = Offset(sin(t * pi * 4) * 0.08, 0),
          );
      }
      if (!isAlive) return false;
      _hop = Offset.zero;
    }
    return true;
  }

  /// Sparks from every flower, for a solved level.
  void celebrate() {
    for (final flower in _flowers) {
      _burst(Offset(flower.x.toDouble(), flower.y.toDouble()), 14);
    }
  }

  void _burst(Offset at, int count) {
    if (reducedMotion) return;
    for (var i = 0; i < count; i++) {
      final speed = Offset.fromDirection(
        _random.nextDouble() * pi * 2,
        0.012 + _random.nextDouble() * 0.03,
      );
      _sparks.add(
        _Spark(
          at,
          speed - const Offset(0, 0.015),
          [..._petalColors, _honey][i % 4],
        ),
      );
    }
  }
}

/// Shows a [Garden] as large as fits.
class GardenView extends StatefulWidget {
  const GardenView(this.garden, {super.key, required this.label});

  final Garden garden;
  final String label;

  @override
  State<GardenView> createState() => _GardenViewState();
}

class _GardenViewState extends State<GardenView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(widget.garden.tick);

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.garden.reducedMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: widget.label,
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _GardenPainter(widget.garden),
        size: Size.infinite,
      ),
    ),
  );
}

class _GardenPainter extends CustomPainter {
  _GardenPainter(this.garden) : super(repaint: garden);

  final Garden garden;

  late Canvas _canvas;

  @override
  bool shouldRepaint(_GardenPainter old) => old.garden != garden;

  double _wave(double value) => garden.reducedMotion ? 0 : sin(value);

  void _circle(double x, double y, double radius, Color color) =>
      _canvas.drawCircle(Offset(x, y), radius, Paint()..color = color);

  void _ellipse(
    double x,
    double y,
    double radiusX,
    double radiusY,
    double rotation,
    Color color,
  ) {
    _canvas
      ..save()
      ..translate(x, y)
      ..rotate(rotation)
      ..drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: radiusX * 2,
          height: radiusY * 2,
        ),
        Paint()..color = color,
      )
      ..restore();
  }

  void _roundRect(Rect rect, double radius, Color color) => _canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(radius)),
    Paint()..color = color,
  );

  Paint _line(Color color, double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size box) {
    _canvas = canvas;
    final size = min(
      box.width / garden.columns,
      box.height / garden.rows,
    ).floorToDouble();
    canvas
      ..save()
      ..translate(
        (box.width - size * garden.columns) / 2,
        (box.height - size * garden.rows) / 2,
      )
      ..clipRect(
        Rect.fromLTWH(0, 0, size * garden.columns, size * garden.rows),
      );

    for (var y = 0; y < garden.rows; y++) {
      for (var x = 0; x < garden.columns; x++) {
        _drawTile(x, y, size);
      }
    }
    _drawTrail(size);
    for (var y = 0; y < garden.rows; y++) {
      for (var x = 0; x < garden.columns; x++) {
        if (garden._map[y][x] == '#') _drawHedge(x * size, y * size, size);
      }
    }
    for (final (index, flower) in garden._flowers.indexed) {
      _drawFlower(flower, size, _petalColors[index % 3]);
    }
    for (final spark in garden._sparks) {
      _circle(
        (spark.at.dx + 0.5) * size,
        (spark.at.dy + 0.5) * size,
        size * 0.05,
        spark.color.withValues(alpha: spark.life.clamp(0, 1)),
      );
    }
    _drawBee(size);
    canvas.restore();
  }

  void _drawTile(int x, int y, double size) {
    final (left, top) = (x * size, y * size);
    final tile = garden._map[y][x];
    _canvas.drawRect(
      Rect.fromLTWH(left, top, size, size),
      Paint()
        ..color = (x + y).isOdd
            ? const Color(0xFFA9E6C9)
            : const Color(0xFFB9EED4),
    );
    if (tile == '~') {
      _roundRect(
        Rect.fromLTWH(
          left + size * 0.05,
          top + size * 0.08,
          size * 0.9,
          size * 0.84,
        ),
        size * 0.3,
        const Color(0xFF8FD3EE),
      );
      final drift = _wave(garden._time / 900 + x * 2) * size * 0.06;
      const shine = Color(0xFFD5F1FB);
      _ellipse(
        left + size * 0.4 + drift,
        top + size * 0.38,
        size * 0.16,
        size * 0.03,
        0,
        shine,
      );
      _ellipse(
        left + size * 0.6 - drift,
        top + size * 0.62,
        size * 0.12,
        size * 0.03,
        0,
        shine,
      );
    } else if (tile == '.' && (x * 7 + y * 5) % 3 == 0) {
      final grass = _line(const Color(0xFF86CFAC), max(1.5, size * 0.03));
      for (final (from, toX, toY) in [(0.3, 0.26, 0.6), (0.36, 0.4, 0.57)]) {
        _canvas.drawLine(
          Offset(left + size * from, top + size * 0.72),
          Offset(left + size * toX, top + size * toY),
          grass,
        );
      }
    }
  }

  /// A dotted line where the bee has been.
  void _drawTrail(double size) {
    final trail = garden._trail;
    final paint = Paint()..color = const Color(0x6614121A);
    var untilNext = 0.0; // in tiles
    for (var i = 1; i < trail.length; i++) {
      final way = trail[i] - trail[i - 1];
      while (untilNext <= way.distance && way.distance > 0) {
        final at =
            trail[i - 1] +
            way * (untilNext / way.distance) +
            const Offset(0.5, 0.5);
        _canvas.drawCircle(at * size, size * 0.0225, paint);
        untilNext += 0.14;
      }
      untilNext -= way.distance;
    }
  }

  void _drawHedge(double x, double y, double size) {
    _roundRect(
      Rect.fromLTWH(x + size * 0.1, y + size * 0.18, size * 0.86, size * 0.8),
      size * 0.24,
      const Color(0x29144632),
    );
    _roundRect(
      Rect.fromLTWH(x + size * 0.06, y + size * 0.06, size * 0.88, size * 0.86),
      size * 0.26,
      const Color(0xFF2F8C66),
    );
    for (final (dx, dy, radius) in [
      (0.3, 0.28, 0.2), (0.66, 0.26, 0.22), (0.48, 0.54, 0.24), //
      (0.22, 0.62, 0.13), (0.78, 0.6, 0.15),
    ]) {
      _circle(
        x + size * dx,
        y + size * dy,
        size * radius,
        const Color(0xFF43A57C),
      );
    }
    for (final (dx, dy, radius) in [
      (0.27, 0.22, 0.07), (0.62, 0.2, 0.08), (0.46, 0.46, 0.08), //
    ]) {
      _circle(
        x + size * dx,
        y + size * dy,
        size * radius,
        const Color(0xFF74C8A3),
      );
    }
  }

  void _drawFlower(_Flower flower, double size, Color color) {
    final cx = (flower.x + 0.5) * size;
    final cy = (flower.y + 0.5) * size;
    final isDone = flower.left == 0;
    final sway = _wave(garden._time / 700 + flower.x * size) * 0.06;
    const leaf = Color(0xFF3F9D76);
    _ellipse(
      cx - size * 0.2,
      cy + size * 0.28,
      size * 0.17,
      size * 0.08,
      0.5,
      leaf,
    );
    _ellipse(
      cx + size * 0.2,
      cy + size * 0.28,
      size * 0.17,
      size * 0.08,
      -0.5,
      leaf,
    );

    final open = 0.8 + flower.bloom * 0.2;
    for (var i = 0; i < 6; i++) {
      final angle = i / 6 * pi * 2 + sway;
      final reach = size * 0.21 * open;
      _ellipse(
        cx + cos(angle) * reach,
        cy + sin(angle) * reach,
        size * 0.17 * open,
        size * 0.115 * open,
        angle,
        isDone ? color : AppColors.white,
      );
    }
    _circle(
      cx,
      cy,
      size * 0.14,
      isDone ? const Color(0xFFFFF3CF) : const Color(0xFFF4D9A8),
    );

    if (!isDone && flower.need > 1) {
      final number = TextPainter(
        text: TextSpan(
          text: '${flower.left}',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: size * 0.22,
            fontFamily: fontOf(FontWeight.w700),
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      number.paint(
        _canvas,
        Offset(cx - number.width / 2, cy + size * 0.01 - number.height / 2),
      );
      number.dispose();
    }
  }

  void _drawBee(double size) {
    final time = garden._time;
    final hover = _wave(time / 180) * size * 0.03;
    final cx = (garden._bee.dx + 0.5) * size;
    final cy = (garden._bee.dy + 0.5) * size;
    _ellipse(
      cx + size * 0.06,
      cy + size * 0.24,
      size * 0.2,
      size * 0.08,
      0,
      const Color(0x38143C2D),
    );

    _canvas
      ..save()
      ..translate(
        cx + garden._hop.dx * size,
        cy - size * 0.08 + hover + garden._hop.dy * size,
      )
      ..rotate(garden._angle);
    final flap = garden.reducedMotion
        ? 0.8
        : 0.65 + sin(time / 45).abs() * 0.35;
    for (final side in [-1, 1]) {
      _ellipse(
        -size * 0.04,
        size * 0.2 * side,
        size * 0.12,
        size * 0.19 * flap,
        0.35 * side,
        const Color(0xE0FFFFFF),
      );
    }
    final body = Rect.fromCenter(
      center: Offset.zero,
      width: size * 0.54,
      height: size * 0.37,
    );
    final dark = Paint()..color = _dark;
    _canvas
      ..drawOval(body, Paint()..color = _honey)
      ..save()
      ..clipPath(Path()..addOval(body))
      ..drawRect(
        Rect.fromLTWH(-size * 0.2, -size * 0.2, size * 0.075, size * 0.4),
        dark,
      )
      ..drawRect(
        Rect.fromLTWH(-size * 0.05, -size * 0.2, size * 0.075, size * 0.4),
        dark,
      )
      ..restore();

    _circle(size * 0.2, 0, size * 0.125, _dark);
    final feelers = Path();
    for (final side in [-1, 1]) {
      _circle(size * 0.25, size * 0.055 * side, size * 0.035, AppColors.white);
      feelers
        ..moveTo(size * 0.29, size * 0.05 * side)
        ..quadraticBezierTo(
          size * 0.38,
          size * 0.07 * side,
          size * 0.4,
          size * 0.14 * side,
        );
    }
    _canvas
      ..drawPath(feelers, _line(_dark, size * 0.025))
      ..restore();
  }
}
