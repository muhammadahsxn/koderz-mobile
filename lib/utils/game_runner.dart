/// The rules of Beeline, and running a program of the student.
///
/// The program runs in a worker inside the locked sandbox, so it can't touch
/// Koderz, and an endless loop can't freeze the app. It sends back a list of
/// what the bee did in every garden, which screens/play/garden.dart shows.
library;

import 'dart:convert';

import '../models/practice.dart';
import '../widgets/sandbox/sandbox_view.dart';

// The same function as in features/game-engine.js of the website.
const _simulateGarden = r'''
function simulateGarden(code, map, start) {
    const DIRECTIONS = [[0, -1], [1, 0], [0, 1], [-1, 0]]; // up, right, down, left
    const MAX_ACTIONS = 600;
    const MAX_QUESTIONS = 20000;

    const flowers = {};
    map.forEach((row, y) => [...row].forEach((tile, x) => {
        if (/[1-9]/.test(tile)) flowers[`${x},${y}`] = Number(tile);
    }));

    let [x, y, direction] = start;
    let questions = 0;
    const steps = [];

    class Stop extends Error {}
    const add = step => {
        steps.push({ ...step, x, y, direction });
        if (steps.length >= MAX_ACTIONS) throw new Stop("The bee got tired. Does your loop ever stop?");
    };
    const ask = answer => () => {
        if (++questions > MAX_QUESTIONS) throw new Stop("Your loop never stops. Does the bee move inside it?");
        return answer();
    };
    const isBlocked = () => {
        const [dx, dy] = DIRECTIONS[direction];
        const tile = map[y + dy]?.[x + dx];
        return tile === undefined || tile === "#";
    };
    const need = () => flowers[`${x},${y}`] || 0;
    const remaining = () => Object.values(flowers).filter(count => count > 0).length;

    const commands = {
        forward(count = 1) {
            if (!Number.isInteger(count) || count < 0) throw new Stop("forward() needs a whole number, like forward(2).");
            for (let i = 0; i < count; i++) {
                if (isBlocked()) {
                    add({ type: "bump" });
                    throw new Stop("Bump! Something is in the way.");
                }
                x += DIRECTIONS[direction][0];
                y += DIRECTIONS[direction][1];
                add({ type: "move" });
            }
        },
        left() { direction = (direction + 3) % 4; add({ type: "turn", by: -1 }); },
        right() { direction = (direction + 1) % 4; add({ type: "turn", by: 1 }); },
        pollinate() {
            if (!need()) {
                add({ type: "miss" });
                throw new Stop("There is no flower here that needs pollen.");
            }
            flowers[`${x},${y}`]--;
            add({ type: "pollinate", left: need() });
        },
        blocked: ask(isBlocked),
        onFlower: ask(() => need() > 0),
        petals: ask(need),
        flowersLeft: ask(remaining)
    };

    let message = "";
    try {
        new Function(...Object.keys(commands), `"use strict";\n${code}`)(...Object.values(commands));
    } catch (error) {
        message = error instanceof Stop ? error.message : `${error.name}: ${error.message}`;
    }

    const left = remaining();
    const won = !message && left === 0;
    if (!message && left) message = `${left} flower${left === 1 ? " still needs" : "s still need"} you.`;
    return { steps, won, message, endless: steps.length >= MAX_ACTIONS };
}''';

enum StepType { move, turn, pollinate, bump, miss }

/// One thing that the bee did, and where it was afterwards.
class BeeStep {
  BeeStep.fromJson(Map<dynamic, dynamic> json)
    : type = StepType.values.byName(json['type'] as String),
      x = (json['x'] as num).toInt(),
      y = (json['y'] as num).toInt(),
      turnBy = (json['by'] as num? ?? 0).toInt(),
      flowerNeeds = (json['left'] as num? ?? 0).toInt();

  final StepType type;
  final int x;
  final int y;

  /// 1 is right, -1 is left.
  final int turnBy;

  /// How often the flower still needs pollinate().
  final int flowerNeeds;
}

/// What happened in one garden.
class GardenResult {
  GardenResult.fromJson(Map<dynamic, dynamic> json)
    : steps = [
        for (final step in json['steps'] as List) BeeStep.fromJson(step as Map),
      ],
      won = json['won'] == true,
      message = '${json['message'] ?? ''}',
      endless = json['endless'] == true;

  final List<BeeStep> steps;
  final bool won;
  final String message;

  /// The loop never ends.
  final bool endless;
}

/// Runs [code] in every garden of the level. [error] is set when it could not
/// run at all.
Future<({List<GardenResult> results, String? error})> runProgram(
  String code,
  GameLevel level,
) async {
  final source = _script(
    '$_simulateGarden\n'
    'onmessage = event => {\n'
    '    const { code, maps, start } = event.data;\n'
    '    postMessage(maps.map(map => simulateGarden(code, map, start)));\n'
    '};',
  );
  final program = _script({
    'code': code,
    'maps': level.maps,
    'start': [level.startX, level.startY, level.direction],
  });
  final message = await runInSandbox('''
<script>
const worker = new Worker(URL.createObjectURL(new Blob([$source], { type: "text/javascript" })));
const reply = data => { clearTimeout(timer); worker.terminate(); parent.postMessage({ source: "koderz-game", ...data }, "*"); };
const timer = setTimeout(() => reply({ error: "Your loop never stops, so the bee never took off." }), 2000);
worker.onmessage = message => reply({ results: message.data });
worker.onerror = () => reply({ error: "The program could not start. Check it for typos." });
worker.postMessage($program);
</script>''');

  if (message is Map && message['results'] is List) {
    return (
      results: [
        for (final result in message['results'] as List)
          GardenResult.fromJson(result as Map),
      ],
      error: null,
    );
  }
  final error = message is Map ? message['error'] : null;
  return (
    results: <GardenResult>[],
    error: '${error ?? 'The program could not start. Please try again.'}',
  );
}

String _script(Object value) => jsonEncode(value).replaceAll('<', r'\u003c');

/// How many building blocks the program uses: commands, loops, ifs and
/// functions.
int countBlocks(String code) {
  final bare = withoutComments(code)
      .replaceAll(RegExp(r'"[^"\n]*"'), '')
      .replaceAll(RegExp(r"'[^'\n]*'"), '');
  return RegExp(
    r'\b(forward|left|right|pollinate)\s*\(|\b(for|while|if|else|function)\b|=>',
  ).allMatches(bare).length;
}

String withoutComments(String code) =>
    code.replaceAll(RegExp(r'/\*[\s\S]*?\*/|//[^\n]*'), '');

int starsFor(int blocks, int par) => switch (blocks) {
  _ when blocks <= par => 3,
  _ when blocks <= (par * 1.5).ceil() => 2,
  _ => 1,
};
