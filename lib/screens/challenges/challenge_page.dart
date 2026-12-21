/// One challenge: the task, an editor, a preview and the checks. Like
/// challenges.html?id=3 of the website.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/practice.dart';
import '../../navigation.dart';
import '../../services/api_client.dart';
import '../../services/content_service.dart';
import '../../services/local_store.dart';
import '../../state/auth_controller.dart';
import '../../utils/challenge_runner.dart';
import '../../utils/highlight.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/code_editor.dart';
import '../../widgets/example_code.dart';
import '../../widgets/form.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/sandbox/sandbox_view.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/toast.dart';

class ChallengePage extends StatelessWidget {
  const ChallengePage(this.challengeId, {super.key});

  final int challengeId;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthController>();
    return AppPage(
      active: AppTab.challenges,
      children: [
        PageLoader(
          refreshOnReturn: false,
          load: () async {
            final stars = auth.practice.load(); // never fails
            final (challenge, nextId) = await ContentService(auth.api)
                .challenge(challengeId);
            await stars;
            return (challenge, nextId, await LocalStore.open());
          },
          skeleton: const TextSkeleton(),
          builder: (context, loaded, _) =>
              _Challenge(loaded.$1, loaded.$2, loaded.$3),
        ),
      ],
    );
  }
}

class _Challenge extends StatefulWidget {
  const _Challenge(this.challenge, this.nextId, this.store);

  final Challenge challenge;
  final int? nextId;
  final LocalStore store;

  @override
  State<_Challenge> createState() => _ChallengeState();
}

class _ChallengeState extends State<_Challenge> {
  late final _challenge = widget.challenge;
  late final _storeKey = 'koderz-challenge-${_challenge.id}';
  late final _code = CodeController(
    _challenge.language,
    text: widget.store.read(_storeKey) ?? _challenge.starter,
  );
  late final _isJs = _challenge.language == CodeLanguage.js;

  // JavaScript only runs when asked.
  late String _page = buildChallengePage(_challenge, _isJs ? '' : _code.text);
  int _pageNumber = 0;
  int _runId = 0;
  Timer? _previewTimer;
  Timer? _giveUpTimer;
  FormMessage? _message;
  List<bool>? _passed;
  bool _isSolved = false;

  @override
  void dispose() {
    _previewTimer?.cancel();
    _giveUpTimer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _show(String page) => setState(() {
    _page = page;
    _pageNumber++; // also when the code is the same
  });

  void _typed() {
    widget.store.write(_storeKey, _code.text);
    if (_isJs) return;
    _previewTimer?.cancel();
    _previewTimer = Timer(
      const Duration(milliseconds: 400),
      () => _show(buildChallengePage(_challenge, _code.text)),
    );
  }

  void _check() {
    _previewTimer?.cancel();
    _giveUpTimer?.cancel();
    _runId++;
    _message = const FormMessage('Checking...');
    _show(buildChallengePage(_challenge, _code.text, _runId));
    _giveUpTimer = Timer(
      const Duration(seconds: 4),
      () => setState(
        () => _message = const FormMessage.error(
          'The checks did not finish. Does your code have a loop that never stops?',
        ),
      ),
    );
  }

  void _startOver() {
    widget.store.remove(_storeKey);
    _code.text = _challenge.starter;
    _show(buildChallengePage(_challenge, _code.text));
  }

  Future<void> _received(Object? message) async {
    final results = CheckResults.read(message, _challenge, _runId);
    if (results == null) return;
    _giveUpTimer?.cancel();
    final passed = results.passed.where((ok) => ok).length;
    final error = results.error ?? '';
    setState(() {
      _passed = results.passed;
      _isSolved = results.isSolved;
      _message = results.isSolved
          ? const FormMessage('Solved! Every check passes.')
          : FormMessage.error(
              '$passed of ${results.passed.length} checks pass. '
                      '${error.length > 200 ? error.substring(0, 200) : error}'
                  .trim(),
            );
    });
    if (!results.isSolved) return;
    try {
      await context.read<AuthController>().practice.save(
        'challenge-${_challenge.id}',
        _challenge.difficulty,
      );
    } on ApiException {
      showToast('Your stars are only saved on this device.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final challenge = _challenge;
    final language = challenge.language;
    final nextId = widget.nextId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Breadcrumb(
          links: [('Challenges', () => openTab(AppTab.challenges))],
          current: challenge.title,
        ),
        Row(
          spacing: 12,
          children: [
            Tag(language.label),
            Tag(difficulties[challenge.difficulty] ?? ''),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          challenge.title,
          style: text.headlineLarge?.copyWith(fontSize: 36),
        ),
        const SizedBox(height: 12),
        Text(challenge.task, style: const TextStyle(fontSize: 17)),
        const SizedBox(height: 18),
        if (challenge.pageHtml.isNotEmpty)
          Disclosure(
            title: const Text("See the page's HTML"),
            child: ExampleCode(
              challenge.pageHtml,
              padding: 14,
              radius: AppRadius.small,
            ),
          ),
        if (challenge.hint.isNotEmpty)
          Disclosure(
            title: const Text('Show a hint'),
            child: Text(challenge.hint),
          ),
        const SectionTitle('Checks', top: 24),
        for (final (index, check) in challenge.checks.indexed)
          _CheckRow(check.text, _passed?[index]),
        const SizedBox(height: 4),
        FormStatus(_message),
        if (_isSolved) ...[
          const SizedBox(height: 10),
          ButtonRow([
            if (nextId != null)
              AppButton(
                'Next challenge',
                kind: ButtonKind.mint,
                onPressed: () => replacePage(ChallengePage(nextId)),
              ),
            AppButton(
              'All challenges',
              kind: ButtonKind.outline,
              onPressed: () => openTab(AppTab.challenges),
            ),
          ]),
        ],
        const SizedBox(height: 28),
        EditorPanel(
          label: 'Your ${language.label}',
          color: language.tone.color,
          height: 300,
          editor: CodeEditor(
            controller: _code,
            label: 'Your ${language.label}',
            onChanged: _typed,
            onRun: _check,
          ),
        ),
        const SizedBox(height: 12),
        ButtonRow([
          AppButton('Check my code', onPressed: _check),
          AppButton(
            'Start over',
            kind: ButtonKind.outline,
            onPressed: _startOver,
          ),
        ]),
        const SizedBox(height: 24),
        SizedBox(
          height: 288,
          child: OutputBox(
            title: 'Preview',
            child: SandboxView(
              key: ValueKey(_pageNumber),
              html: _page,
              onMessage: _received,
            ),
          ),
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow(this.text, this.isPassed);

  final String text;

  /// Null before the first check.
  final bool? isPassed;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: switch (isPassed) {
        null => AppColors.sand,
        true => AppColors.successSoft,
        false => AppColors.dangerSoft,
      },
      borderRadius: BorderRadius.circular(AppRadius.small),
    ),
    child: Row(
      spacing: 12,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
          ),
          child: Text(
            switch (isPassed) {
              null => '',
              true => '✓',
              false => '✗',
            },
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontFamily: fontOf(FontWeight.w700),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.ink, fontSize: 15),
          ),
        ),
      ],
    ),
  );
}
