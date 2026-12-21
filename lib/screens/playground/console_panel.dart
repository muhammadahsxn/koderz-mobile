/// The console under the output. Closed, it shows the newest message.
library;

import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import 'playground_code.dart';

const _error = Color(0xFFFF9AA5);

class ConsolePanel extends StatefulWidget {
  const ConsolePanel({
    super.key,
    required this.lines,
    required this.jsLineCount,
    required this.isOpen,
    required this.onToggle,
    required this.onClear,
    required this.onGoToLine,
  });

  final List<LogLine> lines;
  final int jsLineCount;
  final bool isOpen;
  final VoidCallback onToggle;
  final VoidCallback onClear;
  final ValueChanged<int> onGoToLine;

  @override
  State<ConsolePanel> createState() => _ConsolePanelState();
}

class _ConsolePanelState extends State<ConsolePanel> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(ConsolePanel old) {
    super.didUpdateWidget(old);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final label = Theme.of(context).textTheme.labelMedium;
    // An error stays in the bar until the next run.
    final error = lines.where((line) => line.level == 'error').lastOrNull;
    final newest = error ?? lines.lastOrNull;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.codeBackground,
        borderRadius: BorderRadius.circular(AppRadius.normal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: AppColors.codePanel,
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    expanded: widget.isOpen,
                    child: InkWell(
                      onTap: widget.onToggle,
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          spacing: 10,
                          children: [
                            Icon(
                              widget.isOpen
                                  ? Icons.keyboard_arrow_down
                                  : Icons.keyboard_arrow_up,
                              size: 18,
                              color: AppColors.codeText,
                            ),
                            Text(
                              'Console',
                              style: label?.copyWith(color: AppColors.codeText),
                            ),
                            if (lines.isNotEmpty)
                              Container(
                                constraints: const BoxConstraints(minWidth: 24),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 1,
                                ),
                                decoration: ShapeDecoration(
                                  color: error == null
                                      ? AppColors.codeBorder
                                      : _error,
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  lines.length > 99 ? '99+' : '${lines.length}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: error == null
                                        ? AppColors.codeText
                                        : AppColors.ink,
                                    fontSize: 13,
                                    fontFamily: fontOf(FontWeight.w600),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            if (newest != null && !widget.isOpen)
                              Expanded(
                                child: Text(
                                  newest.text.replaceAll('\n', ' '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: codeStyle(
                                    size: 13,
                                    color: error == null
                                        ? AppColors.codeMuted
                                        : _error,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: widget.onClear,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Clear',
                      style: label?.copyWith(color: AppColors.codeMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.isOpen)
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                children: lines.isEmpty
                    ? [
                        Text(
                          'Messages from console.log() and errors appear here.',
                          style: codeStyle(color: AppColors.codeMuted),
                        ),
                      ]
                    : [for (final line in lines) _line(line)],
              ),
            ),
        ],
      ),
    );
  }

  Widget _line(LogLine line) {
    final (sign, color) = switch (line.level) {
      'error' => ('✖', _error),
      'warn' => ('⚠', AppColors.peach),
      _ => ('›', AppColors.codeText),
    };
    final style = codeStyle(color: color);
    final hasLink = line.jsLine >= 1 && line.jsLine <= widget.jsLineCount;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Wrap(
        spacing: 8,
        children: [
          Text('$sign ${line.text}', style: style),
          if (hasLink)
            InkWell(
              onTap: () => widget.onGoToLine(line.jsLine),
              child: Text(
                'JS line ${line.jsLine}',
                style: style.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: color,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
