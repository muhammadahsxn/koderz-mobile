/// Write HTML, CSS and JavaScript and see it run, like playground.html of the
/// website on a phone: the output is a fourth tab.
///
/// The code and the projects are kept on this device. The code runs in a locked
/// page (widgets/sandbox), never in Koderz itself.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/dashboard.dart';
import '../../models/practice.dart';
import '../../navigation.dart';
import '../../services/api_client.dart';
import '../../services/content_service.dart';
import '../../services/local_store.dart';
import '../../state/auth_controller.dart';
import '../../utils/highlight.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/code_editor.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/sandbox/sandbox_view.dart';
import '../../widgets/sideways_scroll.dart';
import '../../widgets/toast.dart';
import 'console_panel.dart';
import 'playground_code.dart';
import 'projects_dialog.dart';

const _key = 'koderz-playground';
const _maxLogLines = 500;

class PlaygroundPage extends StatefulWidget {
  const PlaygroundPage({super.key, this.example});

  /// The example of a lesson, as (title, html).
  final (String, String)? example;

  @override
  State<PlaygroundPage> createState() => _PlaygroundPageState();
}

class _PlaygroundPageState extends State<PlaygroundPage> {
  final _editors = {
    for (final language in CodeLanguage.values)
      language: CodeController(language),
  };
  final _jsFocus = FocusNode();
  late final Future<List<PlaygroundTemplate>> _templates = ContentService(
    context.read<AuthController>().api,
  ).templates()..ignore();

  LocalStore? _store;
  CodeLanguage _language = CodeLanguage.html;
  bool _showsOutput = false;
  bool _autoRun = false;
  bool _isConsoleOpen = false;
  String? _projectId;

  /// The code as it was opened, to notice changes.
  WebCode? _base;

  ({String html, int jsStart})? _preview;
  int _runNumber = 0;
  final _log = <LogLine>[];

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    for (final editor in _editors.values) {
      editor.dispose();
    }
    _jsFocus.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final store = await LocalStore.open();
    if (!mounted) return;
    final saved = _readCode(store.read(_key));
    setState(() {
      _store = store;
      _autoRun = store.read('$_key-autorun') == '1';
      _isConsoleOpen = store.read('$_key-console') == '1';
      _language = CodeLanguage.values.firstWhere(
        (language) => language.name == store.read('$_key-tab'),
        orElse: () => CodeLanguage.html,
      );
      _base = _readCode(store.read('$_key-base'));
      if (saved != null) _code = saved;
    });

    final example = widget.example;
    if (example != null) {
      _openCode(WebCode(html: example.$2));
    } else if (saved == null) {
      // New here: start with the first template.
      final templates = await _templates.catchError(
        (Object _) => <PlaygroundTemplate>[],
      );
      // Someone who started typing in the meantime keeps that code.
      if (!mounted || !_code.isEmpty || templates.isEmpty) return;
      setState(() {
        _code = templates.first.code;
        _setBase();
      });
    }
  }

  WebCode? _readCode(String? json) {
    try {
      return json == null ? null : WebCode.fromJson(jsonDecode(json) as Json);
    } catch (_) {
      return null;
    }
  }

  WebCode get _code => WebCode(
    html: _editors[CodeLanguage.html]!.text,
    css: _editors[CodeLanguage.css]!.text,
    js: _editors[CodeLanguage.js]!.text,
  );

  set _code(WebCode code) {
    _editors[CodeLanguage.html]!.text = code.html;
    _editors[CodeLanguage.css]!.text = code.css;
    _editors[CodeLanguage.js]!.text = code.js;
  }

  void _setBase() {
    _base = _code;
    _store?.write('$_key-base', jsonEncode(_base));
  }

  void _saveCode() => _store?.write(_key, jsonEncode(_code));

  // ---------- Running ----------

  /// Shows the output and starts the code again.
  void _run() {
    FocusManager.instance.primaryFocus?.unfocus(); // closes the keyboard
    _saveCode();
    setState(() {
      _showsOutput = true;
      _preview = buildPreview(_code);
      _runNumber++;
      _log.clear();
    });
  }

  void _received(Object? message) {
    final line = LogLine.read(message, _preview?.jsStart ?? 0);
    if (line == null || !mounted) return;
    setState(() {
      _log.add(line);
      if (_log.length > _maxLogLines) _log.removeAt(0);
    });
  }

  void _showEditor(CodeLanguage language) {
    _store?.write('$_key-tab', language.name);
    setState(() {
      _language = language;
      _showsOutput = false;
    });
  }

  void _goToLine(int number) {
    final editor = _editors[CodeLanguage.js]!;
    final lines = editor.text.split('\n');
    if (number > lines.length) return;
    final start = lines
        .take(number - 1)
        .fold(0, (sum, line) => sum + line.length + 1);
    _showEditor(CodeLanguage.js);
    // After the editor is on screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _jsFocus.requestFocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        editor.selection = TextSelection(
          baseOffset: start,
          extentOffset: start + lines[number - 1].length,
        );
      });
    });
  }

  // ---------- Templates and projects ----------

  /// Opens other code. Changed code that was not saved goes to "My projects".
  void _openCode(WebCode code, {String? projectId}) {
    final store = _store;
    if (store == null) return;
    final previous = _code;
    if (previous != _base && !previous.isEmpty) {
      ProjectStore(store).save(
        Project(
          id: 'unsaved',
          name: 'Unsaved code',
          code: previous,
          updated: DateTime.now(),
        ),
      );
      showToast('Your last code is in My projects, under Unsaved code.');
    }
    setState(() {
      _code = code;
      _projectId = projectId;
      _showsOutput = false;
      // Don't leave someone looking at an empty tab
      if (_editors[_language]!.text.trim().isEmpty) {
        _language = CodeLanguage.html;
      }
    });
    _setBase();
    _saveCode();
  }

  Future<void> _openProjects() async {
    final store = _store;
    if (store == null) return;
    final choice = await showProjectsDialog(
      templates: _templates,
      projects: ProjectStore(store),
      onDeleted: (id) {
        if (_projectId == id) _projectId = null;
      },
    );
    if (choice is PlaygroundTemplate) _openCode(choice.code);
    if (choice is Project) {
      _openCode(
        choice.code,
        projectId: choice.id == 'unsaved' ? null : choice.id,
      );
    }
  }

  Future<void> _save() async {
    final store = _store;
    if (store == null) return;
    final projects = ProjectStore(store);
    final current = projects.find(_projectId);
    final name = await promptDialog(
      title: 'Name this project',
      value: current?.name ?? 'My project',
    );
    if (name == null || !mounted) return;
    final now = DateTime.now();
    // The same name updates the project, a new name makes a copy
    final id = current != null && current.name == name
        ? current.id
        : 'p${now.millisecondsSinceEpoch}';
    projects.save(Project(id: id, name: name, code: _code, updated: now));
    _projectId = id;
    _setBase();
    showToast('Saved "$name" on this device.');
  }

  Future<void> _download() async {
    final store = _store;
    if (store == null) return;
    final name = ProjectStore(store).find(_projectId)?.name ?? 'koderz-project';
    try {
      await FilePicker.saveFile(
        fileName: downloadName(name),
        bytes: utf8.encode(buildDownload(name, _code)),
        mimeType: 'text/html',
      );
    } catch (error) {
      debugPrint('The download failed: $error');
      showToast('The file could not be saved.', isError: true);
    }
  }

  Future<void> _reset() async {
    try {
      final templates = await _templates;
      if (!mounted) return;
      if (templates.isEmpty) {
        showToast('There are no templates yet.', isError: true);
      } else {
        _openCode(templates.first.code);
      }
    } on ApiException catch (error) {
      showToast(error.message, isError: true);
    }
  }

  /// Ctrl + S saves the project instead of the web page.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final keys = HardwareKeyboard.instance;
    final isSave =
        event.logicalKey == LogicalKeyboardKey.keyS &&
        (keys.isControlPressed || keys.isMetaPressed) &&
        !keys.isShiftPressed &&
        !keys.isAltPressed;
    if (!isSave) return KeyEventResult.ignored;
    if (event is KeyDownEvent) _save();
    return KeyEventResult.handled;
  }

  // ---------- Screen ----------

  @override
  Widget build(BuildContext context) {
    final example = widget.example;
    final text = Theme.of(context).textTheme;
    final hasKeyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: AppPage.fixed(
        active: AppTab.playground,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // While typing on a phone, all the space is for the code.
            if (!hasKeyboard) ...[
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Playground', style: text.headlineMedium),
                        Text(
                          example == null
                              ? 'Write HTML, CSS and JavaScript, then press '
                                    'Run (Ctrl + Enter).'
                              : 'Experimenting with: ${example.$1}. Change '
                                    'anything and press Run.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 96),
                    child: AppButton('Run', onPressed: _run),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SidewaysScroll(
                child: Row(
                  spacing: 8,
                  children: [
                    AppButton(
                      'Templates and projects',
                      kind: ButtonKind.mint,
                      small: true,
                      onPressed: _openProjects,
                    ),
                    for (final (label, action) in [
                      ('Save', _save),
                      ('Download', _download),
                      ('Reset', _reset),
                    ])
                      AppButton(
                        label,
                        kind: ButtonKind.outline,
                        small: true,
                        onPressed: action,
                      ),
                    _autoRunBox(),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_showsOutput) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.normal),
                child: _tabBar(),
              ),
              const SizedBox(height: 10),
              Expanded(child: _output()),
            ] else
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.normal),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _tabBar(),
                      Container(height: 4, color: _language.tone.color),
                      Expanded(
                        child: CodeEditor(
                          key: ValueKey(_language),
                          controller: _editors[_language]!,
                          focusNode: _language == CodeLanguage.js
                              ? _jsFocus
                              : null,
                          label: '${_language.label} code',
                          lineNumbers: true,
                          onChanged: _saveCode,
                          onRun: _run,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _autoRunBox() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: InkWell(
      onTap: () => _setAutoRun(!_autoRun),
      child: Row(
        children: [
          Checkbox(
            value: _autoRun,
            activeColor: AppColors.ink,
            visualDensity: VisualDensity.compact,
            onChanged: (value) => _setAutoRun(value!),
          ),
          const Text('Auto-run'),
        ],
      ),
    ),
  );

  void _setAutoRun(bool value) {
    _store?.write('$_key-autorun', value ? '1' : '0');
    setState(() => _autoRun = value);
    if (value && _showsOutput) _run();
  }

  Widget _tabBar() => ListenableBuilder(
    listenable: Listenable.merge(_editors.values),
    builder: (context, _) => Container(
      color: AppColors.codePanel,
      padding: const EdgeInsets.all(6),
      child: Row(
        spacing: 2,
        children: [
          for (final language in CodeLanguage.values)
            _tab(
              language == CodeLanguage.js ? 'JS' : language.label,
              language.tone.color,
              isActive: !_showsOutput && language == _language,
              // A dot for code, because only one tab is visible
              hasDot: _editors[language]!.text.trim().isNotEmpty,
              onTap: () => _showEditor(language),
            ),
          _tab(
            'Output',
            AppColors.mint,
            isActive: _showsOutput,
            onTap: () {
              if (!_showsOutput) _run();
            },
          ),
        ],
      ),
    ),
  );

  Widget _tab(
    String label,
    Color color, {
    required bool isActive,
    required VoidCallback onTap,
    bool hasDot = false,
  }) {
    final foreground = isActive ? AppColors.ink : color;
    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        child: Material(
          color: isActive ? color : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            hoverColor: isActive ? null : AppColors.codeBorder,
            child: SizedBox(
              height: 44,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 15,
                      fontFamily: fontOf(FontWeight.w600),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (hasDot)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: foreground,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _output() => LayoutBuilder(
    builder: (context, space) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: OutputBox(
            title: 'Output',
            isTall: true,
            titleEnd: TextLink(
              'Full screen',
              size: 14,
              onTap: () => openPage(_FullScreen(_preview!.html)),
            ),
            child: SandboxView(
              key: ValueKey(_runNumber),
              html: _preview!.html,
              allowModals: true,
              onMessage: _received,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: _isConsoleOpen ? max(120, space.maxHeight * 0.4) : 46,
          child: ConsolePanel(
            lines: _log,
            jsLineCount: _editors[CodeLanguage.js]!.text.split('\n').length,
            isOpen: _isConsoleOpen,
            onToggle: () {
              setState(() => _isConsoleOpen = !_isConsoleOpen);
              _store?.write('$_key-console', _isConsoleOpen ? '1' : '0');
            },
            onClear: () => setState(_log.clear),
            onGoToLine: _goToLine,
          ),
        ),
      ],
    ),
  );
}

/// The output on the whole screen.
class _FullScreen extends StatelessWidget {
  const _FullScreen(this.html);

  final String html;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: AppButton(
                'Close',
                kind: ButtonKind.outline,
                small: true,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
          Expanded(child: SandboxView(html: html, allowModals: true)),
        ],
      ),
    ),
  );
}
