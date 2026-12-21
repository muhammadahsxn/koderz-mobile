/// One tab of the admin page: a table, and a form to add or change an item.
/// admin_kinds.dart says what is in them.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/dashboard.dart';
import '../../models/learning.dart';
import '../../services/api_client.dart';
import '../../state/auth_controller.dart';
import '../../widgets/app_button.dart';
import '../../widgets/cards.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/form.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/toast.dart';
import 'admin_kinds.dart';
import 'admin_table.dart';

/// The two boxes of one check of a challenge.
class _Check {
  _Check([String text = '', String test = ''])
    : text = TextEditingController(text: text),
      test = TextEditingController(text: test);

  final TextEditingController text;
  final TextEditingController test;

  void dispose() {
    text.dispose();
    test.dispose();
  }
}

class AdminEditor extends StatefulWidget {
  const AdminEditor(
    this.kind, {
    super.key,
    this.courses = const [],
    required this.onChanged,
  });

  final AdminKind kind;
  final List<Course> courses;

  /// After an item was saved or deleted.
  final VoidCallback onChanged;

  @override
  State<AdminEditor> createState() => _AdminEditorState();
}

class _AdminEditorState extends State<AdminEditor> {
  late final ApiClient _api = context.read<AuthController>().api;
  final _formKey = GlobalKey();

  // The text of every field; for a list to choose from, its value.
  late final _texts = {
    for (final field in _kind.fields)
      if (field.kind != FieldKind.checks)
        field.name: TextEditingController(text: _emptyValue(field)),
  };
  var _checks = [_Check()];

  List<Json>? _items;
  String? _loadError;
  String _courseId = '';

  /// The item that is being edited. Null for a new one.
  int? _editId;
  FormMessage? _message;
  bool _isBusy = false;

  AdminKind get _kind => widget.kind;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final text in _texts.values) {
      text.dispose();
    }
    for (final check in _checks) {
      check.dispose();
    }
    super.dispose();
  }

  // ---------- Table ----------

  Future<void> _load() async {
    final courseId = _courseId;
    try {
      final json = await _api.get(
        '${_kind.path}${courseId.isEmpty ? '' : '?course_id=$courseId'}',
      );
      if (!mounted || courseId != _courseId) return;
      setState(() {
        _items = (json[_kind.listKey] as List).cast<Json>();
        _loadError = null;
        // Suggest the next free place, unless someone is editing
        if (_kind.hasOrder && _editId == null) {
          _texts['sort_order']!.text = _nextOrder;
        }
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _loadError = error.message);
    }
  }

  String get _nextOrder {
    final orders = [
      0,
      for (final item in _items ?? []) item['sort_order'] as int,
    ];
    return '${min(9999, orders.reduce(max) + 10)}';
  }

  Future<void> _delete(Json item) async {
    final isSure = await confirmDialog(
      title:
          _kind.deleteTitle?.call(item) ??
          'Delete "${item['title'] ?? item['name']}"?',
      text: _kind.deleteText?.call(item) ?? '',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (!isSure) return;
    try {
      final json = await _api.delete('${_kind.path}/${item['id']}');
      showToast(_kind.deletedText ?? '${json['message']}');
      if (!mounted) return;
      if (_editId == item['id']) _clearForm();
      widget.onChanged();
      await _load();
    } on ApiException catch (error) {
      showToast(error.message, isError: true);
    }
  }

  // ---------- Form ----------

  String _emptyValue(AdminField field) => field.initial.isEmpty
      ? field.options?.keys.firstOrNull ?? ''
      : field.initial;

  void _setChecks(List<_Check> checks) {
    for (final check in _checks) {
      check.dispose();
    }
    _checks = checks;
  }

  void _edit(Json item) {
    setState(() {
      for (final field in _kind.fields) {
        final value = item[field.name];
        if (field.kind == FieldKind.checks) {
          _setChecks([
            for (final check in (value as List).cast<Json>())
              _Check(check['text'] as String, check['test'] as String),
          ]);
        } else {
          _texts[field.name]!.text = value == null
              ? ''
              : field.show?.call(value as Object) ?? '$value';
        }
      }
      _editId = item['id'] as int;
      _message = null;
    });
    // The form is under the table
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final form = _formKey.currentContext;
      if (form != null) {
        Scrollable.ensureVisible(
          form,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  void _clearForm() => setState(() {
    for (final field in _kind.fields) {
      if (field.kind == FieldKind.checks) {
        _setChecks([_Check()]);
      } else {
        _texts[field.name]!.text = _emptyValue(field);
      }
    }
    _editId = null;
    _message = null;
    if (_kind.hasOrder) _texts['sort_order']!.text = _nextOrder;
  });

  Json _read() => {
    for (final field in _kind.fields)
      field.name: field.kind == FieldKind.checks
          ? [
              for (final check in _checks)
                if ('${check.text.text}${check.test.text}'.trim().isNotEmpty)
                  {
                    'text': check.text.text.trim(),
                    'test': check.test.text.trim(),
                  },
            ]
          : field.parse(_texts[field.name]!.text),
  };

  /// The label of a number that is missing or not a whole number.
  String? _wrongNumber(Json item) => _kind.fields
      .where((field) => field.kind == FieldKind.number)
      .where((field) => item[field.name] is! int)
      .firstOrNull
      ?.label;

  /// Runs the solution. Returns what is wrong, or ''.
  Future<String> _findProblem(Json item) async {
    final test = _kind.test;
    if (test == null || (item['solution'] as String).trim().isEmpty) return '';
    if (_wrongNumber(item) != null) return ''; // the server says what is wrong
    return test(item);
  }

  Future<void> _test() async {
    final item = _read();
    final wrong = _wrongNumber(item);
    final mistake = switch (item) {
      _ when (item['solution'] as String).trim().isEmpty =>
        'Write a solution first. The test runs it.',
      _ when item['checks'] is List && (item['checks'] as List).isEmpty =>
        'Add a check first.',
      _ when wrong != null => '$wrong: write a whole number first.',
      _ => null,
    };
    if (mistake != null) {
      setState(() => _message = FormMessage.error(mistake));
      return;
    }
    setState(() {
      _message = const FormMessage('Testing...');
      _isBusy = true;
    });
    final problem = await _findProblem(item);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _message = problem.isEmpty
          ? const FormMessage(
              'The solution works, and the starter code does not solve it yet.',
            )
          : FormMessage.error(problem);
    });
  }

  Future<void> _save() async {
    final item = _read();
    final mistake = _kind.findMistake?.call(item);
    if (mistake != null) {
      setState(() => _message = FormMessage.error(mistake));
      return;
    }
    setState(() {
      _isBusy = true;
      _message = const FormMessage('Saving...');
    });
    FormMessage message;
    try {
      final problem = await _findProblem(item);
      final isSure =
          problem.isEmpty ||
          await confirmDialog(
            title: 'Save it anyway?',
            text: problem,
            confirmLabel: 'Save anyway',
          );
      if (isSure) {
        final id = _editId;
        final json = id == null
            ? await _api.post(_kind.path, item)
            : await _api.put('${_kind.path}/$id', item);
        message = FormMessage('${json['message']}');
        await _load();
        if (!mounted) return;
        _clearForm();
        widget.onChanged();
      } else {
        message = FormMessage.error(problem);
      }
    } on ApiException catch (error) {
      message = FormMessage.error(error.message);
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _message = message;
    });
  }

  // ---------- Screen ----------

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      Panel(child: _table()),
      KeyedSubtree(key: _formKey, child: _form()),
    ],
  );

  Widget _table() {
    final items = _items;
    const muted = TextStyle(color: AppColors.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelTitle(
          _kind.title,
          end: _kind.hasCourseFilter
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  children: [
                    Text(
                      'Course',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 14,
                        fontFamily: fontOf(FontWeight.w600),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: Semantics(
                        label: 'Course',
                        child: SelectBox(
                          isSmall: true,
                          value: _courseId,
                          options: {
                            '': 'All courses',
                            for (final course in widget.courses)
                              '${course.id}': course.title,
                          },
                          onChanged: (id) {
                            setState(() => _courseId = id);
                            _load();
                          },
                        ),
                      ),
                    ),
                  ],
                )
              : items == null
              ? null
              : Text('${items.length} total', style: muted),
        ),
        if (_loadError != null)
          ErrorAlert(_loadError!)
        else if (items == null)
          const RowsSkeleton()
        else if (items.isEmpty)
          Text(
            _kind.emptyText ??
                'Nothing here yet. Add a ${_kind.one} with the form.',
            style: muted,
          )
        else
          AdminTable(
            head: [for (final column in _kind.columns) column.label, ''],
            rows: [
              for (final item in items)
                [
                  for (final column in _kind.columns) _cell(column, item),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      AppButton(
                        'Edit',
                        kind: ButtonKind.outline,
                        small: true,
                        onPressed: () => _edit(item),
                      ),
                      AppButton(
                        'Delete',
                        kind: ButtonKind.danger,
                        small: true,
                        onPressed: () => _delete(item),
                      ),
                    ],
                  ),
                ],
            ],
          ),
      ],
    );
  }

  Widget _cell(AdminColumn column, Json item) {
    final value = column.value(item);
    if (column.isTag) return Tag.success(value);
    if (column.isLink) {
      return InkWell(
        onTap: () => _kind.open!(item),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 92),
          child: Text(
            value,
            style: const TextStyle(decoration: TextDecoration.underline),
          ),
        ),
      );
    }
    final detail = column.detail?.call(item);
    if (detail == null) return Text(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value),
        Text(
          detail,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }

  Widget _form() => Panel(
    color: AppColors.sand,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelTitle(
          '${_editId == null ? 'Add' : 'Edit'} ${_kind.one}',
          end: _editId == null
              ? null
              : AppButton(
                  'Cancel edit',
                  kind: ButtonKind.outline,
                  small: true,
                  onPressed: _clearForm,
                ),
        ),
        for (final field in _kind.fields) ..._field(field),
        const SizedBox(height: 8),
        ButtonRow([
          AppButton(
            _editId == null ? 'Add ${_kind.one}' : 'Save changes',
            onPressed: _isBusy ? null : _save,
          ),
          if (_kind.test != null)
            AppButton(
              'Test',
              kind: ButtonKind.outline,
              onPressed: _isBusy ? null : _test,
            ),
        ]),
        const SizedBox(height: 10),
        FormStatus(_message),
      ],
    ),
  );

  List<Widget> _field(AdminField field) {
    final text = _texts[field.name];
    final note = field.note == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              field.note!,
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          );
    if (text == null) {
      return [
        FieldLabel(field.label),
        ?note,
        const SizedBox(height: 10),
        for (final check in _checks) _checkFields(check),
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            'Add a check',
            kind: ButtonKind.outline,
            small: true,
            onPressed: () => setState(() => _checks.add(_Check())),
          ),
        ),
        const SizedBox(height: 10),
      ];
    }
    return [
      if (field.options != null)
        LabeledSelect(
          label: field.label,
          value: text.text,
          options: field.options!,
          onChanged: (value) => setState(() => text.text = value),
        )
      else
        LabeledField(
          label: field.label,
          controller: text,
          hint: field.placeholder,
          lines: field.lines,
          maxLength: field.maxLength,
          isCode: field.kind == FieldKind.code,
          keyboardType: field.kind == FieldKind.number
              ? TextInputType.number
              : null,
        ),
      ?note,
      const SizedBox(height: 14),
    ];
  }

  Widget _checkFields(_Check check) => Padding(
    key: ObjectKey(check),
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        LabeledField(
          label: 'What the student reads',
          controller: check.text,
          maxLength: 200,
        ),
        LabeledField(
          label: 'Test',
          controller: check.test,
          lines: 2,
          isCode: true,
        ),
        AppButton(
          'Remove',
          kind: ButtonKind.outline,
          small: true,
          onPressed: () {
            setState(() => _checks.remove(check));
            // Its fields are still on screen until the next frame
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => check.dispose(),
            );
          },
        ),
      ],
    ),
  );
}
