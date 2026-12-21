/// The dark code editor: colours, line numbers, and help while typing. The same
/// rules as features/code-editor.js of the website.
library;

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import '../utils/highlight.dart';

/// Holds the code and paints it in colours.
class CodeController extends TextEditingController {
  CodeController(this.language, {super.text});

  final CodeLanguage language;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) => TextSpan(style: style, children: highlight(text, language));

  /// Writes [insert] at the cursor, or over the selection.
  void type(String insert) {
    final at = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: text.length);
    value = TextEditingValue(
      text: text.replaceRange(at.start, at.end, insert),
      selection: TextSelection.collapsed(offset: at.start + insert.length),
    );
  }
}

/// Keeps the indentation after Enter, and closes brackets and quotes. Works on
/// the text and not on keys, so that a phone keyboard gets it too.
class CodeTypingHelp extends TextInputFormatter {
  static const _pairs = {
    '(': ')', '[': ']', '{': '}', '"': '"', "'": "'", '`': '`', //
  };

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final selection = oldValue.selection;
    if (!selection.isValid) return newValue;
    final text = oldValue.text;
    final (start, end) = (selection.start, selection.end);

    // Only when exactly one character was typed
    final before = text.substring(0, start);
    final after = text.substring(end);
    final typed = newValue.text.length == before.length + 1 + after.length
        ? newValue.text[start]
        : '';
    if (typed.isEmpty || newValue.text != '$before$typed$after') {
      return newValue;
    }

    final next = after.isEmpty ? '' : after[0];
    final previous = before.isEmpty ? '' : before[before.length - 1];
    TextEditingValue result(String text, int cursor) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    );

    if (typed == '\n') {
      final line = before.substring(before.lastIndexOf('\n') + 1);
      final indent = RegExp(r'^\s*').stringMatch(line)!;
      final opensBlock = RegExp(r'[{(\[]$').hasMatch(line.trimRight());
      final first = '\n$indent${opensBlock ? '    ' : ''}';
      final rest = opensBlock && RegExp(r'[})\]]').hasMatch(next)
          ? '\n$indent'
          : '';
      return result('$before$first$rest$after', start + first.length);
    }
    if (start != end) return newValue;
    // Typing a closing character that is already there just steps over it
    if (next == typed && _pairs.containsValue(typed)) {
      return result(text, start + 1);
    }
    final closing = _pairs[typed];
    if (closing == null || !RegExp(r'^[\s)\]};,]?$').hasMatch(next)) {
      return newValue;
    }
    final isQuote = closing == typed;
    if (isQuote && RegExp(r'\w').hasMatch(previous)) return newValue; // don't
    return result('$before$typed$closing$after', start + 1);
  }
}

class CodeEditor extends StatefulWidget {
  const CodeEditor({
    super.key,
    required this.controller,
    required this.label,
    this.focusNode,
    this.lineNumbers = false,
    this.onChanged,
    this.onRun,
  });

  final CodeController controller;

  /// For screen readers.
  final String label;
  final FocusNode? focusNode;
  final bool lineNumbers;

  /// Only for what the user types, not for code that is set by the app.
  final VoidCallback? onChanged;

  /// Ctrl + Enter.
  final VoidCallback? onRun;

  @override
  State<CodeEditor> createState() => _CodeEditorState();
}

class _CodeEditorState extends State<CodeEditor> {
  static const _size = 16.0; // as on the website on phones
  static const _gutter = 50.0;

  final _vertical = ScrollController();
  final _horizontal = ScrollController();

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final isCommand = keys.isControlPressed || keys.isMetaPressed;
    if (event.logicalKey == LogicalKeyboardKey.enter &&
        isCommand &&
        widget.onRun != null) {
      widget.onRun!();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.tab &&
        !isCommand &&
        !keys.isShiftPressed &&
        !keys.isAltPressed) {
      widget.controller.type('    ');
      widget.onChanged?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final style = codeStyle(size: _size);
    final left = widget.lineNumbers ? 10.0 : 18.0;
    return ColoredBox(
      color: AppColors.codeBackground,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, field) {
          final lines = widget.controller.text.split('\n');
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.lineNumbers) _numbers(lines.length, style),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, space) => SingleChildScrollView(
                    controller: _horizontal,
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    // As wide as the longest line, because code never wraps.
                    child: SizedBox(
                      width: max(
                        space.maxWidth,
                        _widest(lines, style) + left + 24,
                      ),
                      child: field,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: Focus(
          canRequestFocus: false,
          onKeyEvent: _onKey,
          child: TextSelectionTheme(
            data: const TextSelectionThemeData(
              selectionColor: Color(0x59B4ABFB),
              selectionHandleColor: AppColors.lavenderDeep,
            ),
            child: Semantics(
              label: widget.label,
              child: TextField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                scrollController: _vertical,
                expands: true,
                maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                autocorrect: false,
                enableSuggestions: false,
                smartDashesType: SmartDashesType.disabled,
                smartQuotesType: SmartQuotesType.disabled,
                textCapitalization: TextCapitalization.none,
                inputFormatters: [CodeTypingHelp()],
                onChanged: (_) => widget.onChanged?.call(),
                cursorColor: AppColors.white,
                style: style,
                strutStyle: StrutStyle.fromTextStyle(
                  style,
                  forceStrutHeight: true,
                ),
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.fromLTRB(left, 14, 18, 14),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The width of the longest line. All letters are equally wide, except the
  /// rare ones that the code font doesn't have, such as emoji.
  double _widest(List<String> lines, TextStyle style) {
    final longest = lines.reduce((a, b) => b.length > a.length ? b : a);
    final painter = TextPainter(
      text: TextSpan(text: longest, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  Widget _numbers(int count, TextStyle style) => ExcludeSemantics(
    child: ClipRect(
      child: SizedBox(
        width: _gutter,
        child: AnimatedBuilder(
          animation: _vertical,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, _vertical.hasClients ? -_vertical.offset : 0),
            child: child,
          ),
          child: OverflowBox(
            alignment: Alignment.topRight,
            maxHeight: double.infinity,
            child: Padding(
              padding: const EdgeInsets.only(top: 14, right: 10),
              child: Text(
                [for (var i = 1; i <= count; i++) i].join('\n'),
                textAlign: TextAlign.right,
                style: style.copyWith(color: AppColors.codeMuted),
                strutStyle: StrutStyle.fromTextStyle(
                  style,
                  forceStrutHeight: true,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The editor in a box with a coloured label above it.
class EditorPanel extends StatelessWidget {
  const EditorPanel({
    super.key,
    required this.label,
    required this.color,
    required this.height,
    required this.editor,
    this.labelEnd,
  });

  final String label;
  final String? labelEnd;
  final Color color;
  final double height;
  final CodeEditor editor;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.normal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: DefaultTextStyle.merge(
              style: Theme.of(context).textTheme.titleSmall,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text(label), if (labelEnd != null) Text(labelEnd!)],
              ),
            ),
          ),
          Expanded(child: editor),
        ],
      ),
    ),
  );
}

/// The white box with the output of code, under a mint title.
class OutputBox extends StatelessWidget {
  const OutputBox({
    super.key,
    required this.title,
    required this.child,
    this.titleEnd,
    this.isTall = false,
  });

  final String title;
  final Widget? titleEnd;

  /// A higher title bar, for the playground.
  final bool isTall;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.normal),
    ),
    foregroundDecoration: BoxDecoration(
      border: Border.all(color: AppColors.sandDeep),
      borderRadius: BorderRadius.circular(AppRadius.normal),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: AppColors.mint,
          constraints: BoxConstraints(minHeight: isTall ? 58 : 0),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              ?titleEnd,
            ],
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}
