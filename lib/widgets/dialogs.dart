/// The pop-ups of Koderz: a question, or a name to type. Both return when the
/// user is done. See ui/dialogs.js of the website.
library;

import 'package:material_ui/material_ui.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../config/theme.dart';
import '../navigation.dart';
import 'app_button.dart';
import 'form.dart';

/// Shows [child] in a cream window over the page.
Future<T?> showAppDialog<T>({
  required WidgetBuilder builder,
  double maxWidth = 440,
}) => showDialog<T>(
  context: navigatorKey.currentContext!,
  barrierColor: const Color(0x8C14121A),
  builder: (context) => PointerInterceptor(
    child: Dialog(
      backgroundColor: AppColors.window,
      insetPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: MediaQuery.sizeOf(context).height * 0.07,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.large),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: builder(context),
        ),
      ),
    ),
  ),
);

/// True when the user agrees.
Future<bool> confirmDialog({
  required String title,
  String text = '',
  String confirmLabel = 'OK',
  bool danger = false,
}) async {
  final answer = await showAppDialog<bool>(
    builder: (context) => _DialogBody(
      title: title,
      text: text,
      confirmLabel: confirmLabel,
      danger: danger,
      onConfirm: () => Navigator.pop(context, true),
    ),
  );
  return answer ?? false;
}

/// The typed name, or null when the user cancels.
Future<String?> promptDialog({
  required String title,
  String text = '',
  String value = '',
  String confirmLabel = 'Save',
}) => showAppDialog<String>(
  builder: (_) => _Prompt(
    title: title,
    text: text,
    value: value,
    confirmLabel: confirmLabel,
  ),
);

class _Prompt extends StatefulWidget {
  const _Prompt({
    required this.title,
    required this.text,
    required this.value,
    required this.confirmLabel,
  });

  final String title;
  final String text;
  final String value;
  final String confirmLabel;

  @override
  State<_Prompt> createState() => _PromptState();
}

class _PromptState extends State<_Prompt> {
  late final _name = TextEditingController(text: widget.value)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.value.length,
    );
  bool _isEmpty = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _isEmpty = true);
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => _DialogBody(
    title: widget.title,
    text: widget.text,
    confirmLabel: widget.confirmLabel,
    onConfirm: _submit,
    field: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          maxLength: 60,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(counterText: ''),
        ),
        const SizedBox(height: 12),
        FormStatus(
          _isEmpty ? const FormMessage.error('Type a name first.') : null,
        ),
      ],
    ),
  );
}

class _DialogBody extends StatelessWidget {
  const _DialogBody({
    required this.title,
    required this.text,
    required this.confirmLabel,
    required this.onConfirm,
    this.danger = false,
    this.field,
  });

  final String title;
  final String text;
  final String confirmLabel;
  final VoidCallback onConfirm;
  final bool danger;
  final Widget? field;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24),
      ),
      if (text.isNotEmpty) ...[const SizedBox(height: 10), Text(text)],
      if (field != null) ...[const SizedBox(height: 16), ?field],
      SizedBox(height: field == null ? 22 : 8),
      Align(
        alignment: Alignment.centerRight,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton(
              'Cancel',
              kind: ButtonKind.outline,
              onPressed: () => Navigator.pop(context),
            ),
            AppButton(
              confirmLabel,
              kind: danger ? ButtonKind.danger : ButtonKind.primary,
              onPressed: onConfirm,
            ),
          ],
        ),
      ),
    ],
  );
}
