/// The Beeline game, like play.html of the website. The levels come from the
/// database. Works without an account.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/practice.dart';
import '../../navigation.dart';
import '../../services/api_client.dart';
import '../../services/content_service.dart';
import '../../services/local_store.dart';
import '../../state/auth_controller.dart';
import '../../utils/format.dart';
import '../../utils/game_runner.dart';
import '../../utils/highlight.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/code_editor.dart';
import '../../widgets/example_code.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/toast.dart';
import 'garden.dart';
import 'sound.dart';

const _commands = [
  ('forward();', 'forward()', 'one tile, or forward(3)'),
  ('left();', 'left()', 'turn left'),
  ('right();', 'right()', 'turn right'),
  ('pollinate();', 'pollinate()', 'pollinate the flower below'),
  ('blocked()', 'blocked()', 'true when the way is blocked'),
  ('onFlower()', 'onFlower()', 'true above a flower in need'),
  ('petals()', 'petals()', 'pollinations it still needs'),
  ('flowersLeft()', 'flowersLeft()', 'flowers still in need'),
];

class PlayPage extends StatelessWidget {
  const PlayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthController>();
    return AppPage(
      active: AppTab.play,
      children: [
        PageLoader(
          refreshOnReturn: false,
          load: () async {
            final stars = auth.practice.load(); // never fails
            final levels = await ContentService(auth.api).levels();
            await stars;
            if (levels.isEmpty) {
              throw const ApiException('There are no levels yet.');
            }
            return (levels, await LocalStore.open());
          },
          skeleton: const TextSkeleton(),
          builder: (context, loaded, _) => _Game(loaded.$1, loaded.$2),
        ),
      ],
    );
  }
}

class _Game extends StatefulWidget {
  const _Game(this.levels, this.store);

  final List<GameLevel> levels;
  final LocalStore store;

  @override
  State<_Game> createState() => _GameState();
}

class _GameState extends State<_Game> {
  late final _practice = context.read<AuthController>().practice;
  late final _sound = GameSound(widget.store);
  late final _garden = Garden(beep: _sound.beep);
  final _code = CodeController(CodeLanguage.js);
  final _codeFocus = FocusNode();
  final _gardenKey = GlobalKey();

  int _index = 0;
  int _gardenIndex = 0;
  bool _isPlaying = false;
  (String, Color) _status = ('', AppColors.text);

  /// The stars and blocks of the program that just solved the level.
  ({int stars, int blocks})? _win;

  List<GameLevel> get _levels => widget.levels;
  GameLevel get _level => _levels[_index];
  String get _codeKey => 'koderz-game-code-${_level.id}';

  @override
  void initState() {
    super.initState();
    // Start at the first level that is not solved yet
    final next = _levels.indexWhere((level) => _starsOf(level) == 0);
    _open(next < 0 ? 0 : next);
  }

  @override
  void dispose() {
    _garden
      ..newRun()
      ..dispose();
    _sound.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  int _starsOf(GameLevel level) => _practice.starsOf('game-${level.id}');

  bool _isUnlocked(int index) =>
      index == 0 ||
      _starsOf(_levels[index - 1]) > 0 ||
      _starsOf(_levels[index]) > 0;

  // ---------- Running a program ----------

  void _showGarden(int index) {
    _gardenIndex = index;
    _garden.show(_level, index);
  }

  void _say(String message, [Color color = AppColors.text]) =>
      setState(() => _status = (message, color));

  Future<void> _play() async {
    FocusManager.instance.primaryFocus?.unfocus(); // closes the keyboard
    _showBee();
    final run = _garden.newRun();
    final code = _code.text;
    widget.store.write(_codeKey, code);
    _win = null;
    if (withoutComments(code).trim().isEmpty) {
      _isPlaying = false;
      _say('Write a command first, like forward(2);', AppColors.danger);
      return;
    }

    _isPlaying = true;
    _showGarden(0);
    _say('Flying...');
    final (:results, :error) = await runProgram(code, _level);
    if (!mounted || !_garden.isCurrentRun(run)) return;

    var problem = error;
    for (final (index, result) in results.indexed) {
      setState(() => _showGarden(index));
      // A loop that never ends: the start is enough to see what happens
      final steps = result.endless
          ? result.steps.take(40).toList()
          : result.steps;
      if (!await _garden.play(steps, run)) return;
      if (!result.won) {
        problem = result.message;
        break;
      }
      final isLast = index == results.length - 1;
      if (!await _garden.animate(isLast ? 250 : 500, run)) return;
    }
    if (!mounted) return;
    _isPlaying = false;
    if (problem != null) {
      _say(problem, AppColors.danger);
    } else {
      await _celebrate(code);
    }
  }

  /// On a phone the garden is above the editor, out of sight while you type.
  /// Scroll it back into view, so you can watch the bee fly.
  void _showBee() {
    final garden = _gardenKey.currentContext;
    if (garden == null) return;
    Scrollable.ensureVisible(
      garden,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    );
  }

  void _stop() {
    _garden.newRun();
    _isPlaying = false;
    _showGarden(0);
    _say('');
  }

  Future<void> _celebrate(String code) async {
    final blocks = countBlocks(code);
    final stars = starsFor(blocks, _level.par);
    for (final (index, note) in [523.0, 659.0, 784.0, 1047.0].indexed) {
      _sound.beep(note, 0.2, index * 0.1);
    }
    _garden.celebrate();
    _win = (stars: stars, blocks: blocks);
    _say('Every flower is pollinated.', AppColors.success);
    try {
      final saving = _practice.save('game-${_level.id}', stars);
      setState(() {}); // the stars are counted at once
      await saving;
    } on ApiException {
      showToast('Your stars are only saved on this device.', isError: true);
    }
  }

  // ---------- Levels ----------

  void _open(int index) {
    _garden.newRun();
    _index = index;
    _win = null;
    _isPlaying = false;
    _status = ('', AppColors.text);
    _code.text = widget.store.read(_codeKey) ?? _level.starter;
    _showGarden(0);
  }

  void _startOver() {
    _stop();
    widget.store.remove(_codeKey);
    _code.text = _level.starter;
  }

  void _insert(String command) {
    _codeFocus.requestFocus();
    _code.type(command);
  }

  // ---------- Screen ----------

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = _levels.fold(0, (sum, level) => sum + _starsOf(level));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHead(
          'Beeline',
          text: 'Write JavaScript to guide the bee. Every flower needs pollen.',
          end: Tag('$total of ${_levels.length * 3} stars'),
        ),
        _levelPicker(),
        const SizedBox(height: 16),
        AspectRatio(
          key: _gardenKey,
          aspectRatio: 4 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.normal),
            child: ColoredBox(
              color: const Color(0xFF7CC9A6),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  GardenView(
                    _garden,
                    label:
                        'Garden for level ${_index + 1}, ${_level.title}. '
                        '${_level.goal}',
                  ),
                  if (_win != null) _winPanel(_win!),
                ],
              ),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 14,
                    ),
                    child: Text(
                      _status.$1,
                      style: TextStyle(
                        color: _status.$2,
                        fontFamily: fontOf(FontWeight.w600),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              if (_level.maps.length > 1)
                Tag('Garden ${_gardenIndex + 1} of ${_level.maps.length}'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Tag(_level.teaches),
            Text(
              'Three stars: ${_level.par} blocks or fewer',
              style: const TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text('${_index + 1}. ${_level.title}', style: text.headlineMedium),
        const SizedBox(height: 12),
        Text(_level.goal),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: _code,
          builder: (context, _) => EditorPanel(
            label: 'Your program',
            labelEnd: plural(countBlocks(_code.text), 'block'),
            color: AppColors.peach,
            height: 280,
            editor: CodeEditor(
              controller: _code,
              focusNode: _codeFocus,
              label: 'Your program',
              onRun: _play,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ButtonRow([
          AppButton(
            _isPlaying ? 'Stop' : 'Run',
            onPressed: _isPlaying ? _stop : _play,
          ),
          AppButton(
            'Start over',
            kind: ButtonKind.outline,
            onPressed: _startOver,
          ),
          AppButton(
            _sound.isOn ? 'Sound off' : 'Sound on',
            kind: ButtonKind.outline,
            onPressed: () {
              setState(_sound.toggle);
              _sound.beep(523);
            },
          ),
        ]),
        const SizedBox(height: 12),
        Disclosure(
          title: const Text('Commands (tap to insert)'),
          isOpen: true,
          child: TwoColumns(
            gap: 6,
            children: [
              for (final (insert, name, meaning) in _commands)
                _Command(name, meaning, onTap: () => _insert(insert)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _levelPicker() => GridView.count(
    crossAxisCount: 6,
    mainAxisSpacing: 8,
    crossAxisSpacing: 8,
    shrinkWrap: true,
    padding: EdgeInsets.zero,
    physics: const NeverScrollableScrollPhysics(),
    children: [
      for (final (index, level) in _levels.indexed)
        _LevelButton(
          number: index + 1,
          title: level.title,
          stars: _starsOf(level),
          isActive: index == _index,
          onTap: _isUnlocked(index) ? () => setState(() => _open(index)) : null,
        ),
    ],
  );

  Widget _winPanel(({int stars, int blocks}) win) {
    final isLast = _index == _levels.length - 1;
    final title = Theme.of(context).textTheme.headlineMedium;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: 320,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
          decoration: BoxDecoration(
            color: AppColors.window,
            borderRadius: BorderRadius.circular(AppRadius.normal),
            boxShadow: const [
              BoxShadow(
                color: Color(0x59143C2D),
                blurRadius: 50,
                offset: Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Stars(win.stars, size: 44, fillColor: const Color(0xFFFFC94D)),
              Text(
                isLast ? 'The whole garden is in bloom' : 'In full bloom',
                textAlign: TextAlign.center,
                style: title,
              ),
              Text(
                'You used ${plural(win.blocks, 'block')}.'
                '${win.stars < 3 ? ' Use ${_level.par} or fewer for three stars.' : ''}',
                textAlign: TextAlign.center,
              ),
              ButtonRow([
                if (isLast)
                  AppButton(
                    'Try a challenge',
                    small: true,
                    onPressed: () => openTab(AppTab.challenges),
                  )
                else
                  AppButton(
                    'Next level',
                    small: true,
                    onPressed: () => setState(() => _open(_index + 1)),
                  ),
                AppButton(
                  'Keep editing',
                  kind: ButtonKind.outline,
                  small: true,
                  onPressed: () {
                    setState(() => _win = null);
                    _codeFocus.requestFocus();
                  },
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelButton extends StatelessWidget {
  const _LevelButton({
    required this.number,
    required this.title,
    required this.stars,
    required this.isActive,
    required this.onTap,
  });

  final int number;
  final String title;
  final int stars;
  final bool isActive;

  /// Null for a locked level.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? AppColors.white
        : onTap == null
        ? const Color(0xFF8D848C)
        : AppColors.ink;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: isActive,
      label:
          'Level $number: $title, '
          '${onTap == null ? 'locked' : '$stars of 3 stars'}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: isActive
            ? AppColors.ink
            : stars > 0
            ? AppColors.mint
            : AppColors.sand,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                Text(
                  '$number',
                  style: TextStyle(
                    color: color,
                    fontFamily: fontOf(FontWeight.w700),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Stars(stars, size: 12, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Command extends StatelessWidget {
  const _Command(this.name, this.meaning, {required this.onTap});

  final String name;
  final String meaning;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(AppRadius.small),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      hoverColor: AppColors.peach,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: codeStyle(
                size: 13,
                color: AppColors.ink,
                weight: FontWeight.w600,
              ),
            ),
            Text(
              meaning,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
