/// The first page for visitors, like index.html of the website.
library;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import '../config/tones.dart';
import '../navigation.dart';
import '../utils/highlight.dart';
import '../widgets/app_button.dart';
import '../widgets/cards.dart';
import '../widgets/form.dart';
import '../widgets/sideways_scroll.dart';

const _demoHtml = '<button id="hello">Click me</button>\n\n<script>\n';
const _demoScript = '''
  const btn = document.getElementById("hello");
  btn.onclick = () => {
    btn.textContent = "You ran it!";
  };
''';

const _cards = [
  (
    Tone.html,
    'Course',
    'HTML',
    'Structure pages with headings, links, images and forms.',
  ),
  (
    Tone.css,
    'Course',
    'CSS',
    'Style them with color, spacing, Flexbox and Grid.',
  ),
  (
    Tone.javascript,
    'Course',
    'JavaScript',
    'Make them respond with functions, events and the DOM.',
  ),
  (
    Tone.other,
    'Game',
    'Beeline',
    'Write JavaScript to steer a bee through 12 gardens. No account needed.',
  ),
];

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Logo(),
                  const Spacer(),
                  TextButton(
                    onPressed: () => openTab(AppTab.login),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      textStyle: text.labelLarge,
                    ),
                    child: const Text('Log in'),
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    'Sign up',
                    small: true,
                    onPressed: () => openTab(AppTab.signup),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Text('Learn to build for the web', style: text.displayLarge),
              const SizedBox(height: 20),
              const Text(
                'Short lessons in HTML, CSS and JavaScript. Read one, change '
                'the code, and see it run in your browser.',
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  AppButton(
                    'Start learning free',
                    onPressed: () => openTab(AppTab.signup),
                  ),
                  AppButton(
                    'Play the coding game',
                    kind: ButtonKind.outline,
                    onPressed: () => openTab(AppTab.play),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const _Demo(),
              const SizedBox(height: 32),
              for (final (tone, kind, title, about) in _cards)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ToneCard(
                    tone: tone,
                    top: [Text(kind)],
                    bottom: [
                      Text(title, style: text.titleLarge),
                      Text(
                        about,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                        ),
                      ),
                    ],
                    onTap: () => openTab(
                      tone == Tone.other ? AppTab.play : AppTab.signup,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Text('Koderz.', style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// A piece of code, with the button that it makes.
class _Demo extends StatefulWidget {
  const _Demo();

  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> {
  bool _wasClicked = false;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(AppRadius.large),
    ),
    child: Column(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.codeBackground,
            borderRadius: BorderRadius.circular(AppRadius.normal),
          ),
          child: SidewaysScroll(
            padding: const EdgeInsets.all(22),
            child: Text.rich(
              TextSpan(
                children: [
                  ...highlight(_demoHtml, CodeLanguage.html),
                  ...highlight(_demoScript, CodeLanguage.js),
                  ...highlight('</script>', CodeLanguage.html),
                ],
              ),
              softWrap: false,
              style: codeStyle(height: 1.75),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          height: 128,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.normal),
          ),
          child: AppButton(
            _wasClicked ? 'You ran it!' : 'Click me',
            kind: ButtonKind.mint,
            onPressed: () => setState(() => _wasClicked = true),
          ),
        ),
      ],
    ),
  );
}
