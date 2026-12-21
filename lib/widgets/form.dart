/// Logo, form fields, and the messages of a form.
library;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) => Text(
    'Koderz',
    style: TextStyle(
      color: AppColors.ink,
      fontSize: size,
      fontFamily: fontOf(FontWeight.w700),
      fontWeight: FontWeight.w700,
      letterSpacing: -0.04 * size,
      height: 1.3,
    ),
  );
}

/// A form field with its label above it. Password fields get a button that
/// shows the text.
class LabeledField extends StatefulWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.labelEnd,
    this.isPassword = false,
    this.enabled = true,
    this.lines = 1,
    this.isCode = false,
    this.keyboardType,
    this.autofillHints,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;

  /// Something at the right end of the label, such as a link.
  final Widget? labelEnd;
  final bool isPassword;
  final bool enabled;
  final int lines;
  final bool isCode;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  /// Set this on the last field: its keyboard then shows "done", not "next".
  final VoidCallback? onSubmitted;

  @override
  State<LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<LabeledField> {
  late bool _isHidden = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    final onSubmitted = widget.onSubmitted;
    final isLong = widget.lines > 1;
    final action = isLong
        ? TextInputAction.newline
        : onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done;
    final plain = !widget.isPassword && !widget.isCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: ExcludeSemantics(child: FieldLabel(widget.label))),
            ?widget.labelEnd,
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: widget.controller,
            enabled: widget.enabled,
            obscureText: _isHidden,
            autocorrect: plain,
            enableSuggestions: plain,
            minLines: isLong ? widget.lines : null,
            maxLines: isLong ? 16 : 1,
            keyboardType: isLong
                ? TextInputType.multiline
                : widget.keyboardType,
            autofillHints: widget.autofillHints,
            maxLength: widget.maxLength,
            textInputAction: action,
            onChanged: widget.onChanged,
            onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
            cursorColor: widget.isCode ? AppColors.white : null,
            style: widget.isCode
                ? codeStyle()
                : Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: widget.enabled ? AppColors.ink : AppColors.muted,
                    height: 1.4,
                  ),
            decoration: InputDecoration(
              hintText: widget.hint,
              constraints: isLong && !widget.isCode
                  ? const BoxConstraints(minHeight: 110)
                  : null,
              fillColor: widget.isCode
                  ? AppColors.codeBackground
                  : widget.enabled
                  ? null
                  : AppColors.sand,
              counterText: '', // maxLength without "0/100" under the field
              suffixIcon: widget.isPassword
                  ? IconButton(
                      tooltip: _isHidden ? 'Show password' : 'Hide password',
                      icon: Icon(
                        _isHidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _isHidden = !_isHidden),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// A list to choose one thing from.
class LabeledSelect extends StatelessWidget {
  const LabeledSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String? value;

  /// As value: text.
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(child: FieldLabel(label)),
      const SizedBox(height: 10),
      Semantics(
        label: label,
        child: SelectBox(value: value, options: options, onChanged: onChanged),
      ),
    ],
  );
}

class SelectBox extends StatelessWidget {
  const SelectBox({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.isSmall = false,
  });

  final String? value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  final bool isSmall;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      contentPadding: isSmall
          ? const EdgeInsets.fromLTRB(10, 8, 4, 8)
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: options.containsKey(value) ? value : null,
        isExpanded: true,
        isDense: true,
        borderRadius: BorderRadius.circular(AppRadius.small),
        dropdownColor: AppColors.white,
        focusColor: Colors.transparent,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: AppColors.ink,
          height: 1.4,
          fontSize: isSmall ? 15 : null,
        ),
        items: [
          for (final MapEntry(:key, :value) in options.entries)
            DropdownMenuItem(
              value: key,
              child: Text(value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) => onChanged(value!),
      ),
    ),
  );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) =>
      Text(label, style: Theme.of(context).textTheme.titleSmall);
}

/// What happened after pressing a button: green, or red for a problem.
class FormMessage {
  const FormMessage(this.text) : isError = false;
  const FormMessage.error(this.text) : isError = true;

  final String text;
  final bool isError;
}

class FormStatus extends StatelessWidget {
  const FormStatus(this.message, {super.key});

  final FormMessage? message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true, // screen readers say it when it changes
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 22),
      child: Text(
        message?.text ?? '',
        style: TextStyle(
          color: message?.isError ?? false
              ? AppColors.danger
              : AppColors.success,
          fontSize: 14,
          fontFamily: fontOf(FontWeight.w600),
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

/// Red box for when something could not be loaded.
class ErrorAlert extends StatelessWidget {
  const ErrorAlert(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: AppColors.danger,
          fontFamily: fontOf(FontWeight.w600),
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
