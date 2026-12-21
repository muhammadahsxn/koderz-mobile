/// The window with the templates and the saved projects.
library;

import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../models/practice.dart';
import '../../utils/format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/form.dart';
import '../../widgets/skeleton.dart';
import 'playground_code.dart';

/// Returns what the user wants to open: a [PlaygroundTemplate] or a [Project].
Future<Object?> showProjectsDialog({
  required Future<List<PlaygroundTemplate>> templates,
  required ProjectStore projects,
  required ValueChanged<String> onDeleted,
}) => showAppDialog<Object>(
  maxWidth: 820,
  builder: (_) => _Projects(templates, projects, onDeleted),
);

class _Projects extends StatefulWidget {
  const _Projects(this.templates, this.projects, this.onDeleted);

  final Future<List<PlaygroundTemplate>> templates;
  final ProjectStore projects;
  final ValueChanged<String> onDeleted;

  @override
  State<_Projects> createState() => _ProjectsState();
}

class _ProjectsState extends State<_Projects> {
  Future<void> _delete(Project project) async {
    final isSure = await confirmDialog(
      title: 'Delete "${project.name}"?',
      text: "You can't get it back.",
      confirmLabel: 'Delete',
      danger: true,
    );
    if (!isSure) return;
    widget.projects.delete(project.id);
    widget.onDeleted(project.id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleLarge;
    final projects = widget.projects.all();
    const muted = TextStyle(color: AppColors.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(child: Text('Start from a template', style: title)),
            AppButton(
              'Close',
              kind: ButtonKind.outline,
              small: true,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FutureBuilder(
          future: widget.templates,
          builder: (context, snapshot) {
            if (snapshot.hasError) return ErrorAlert('${snapshot.error}');
            final templates = snapshot.data;
            if (templates == null) {
              return const Skeleton(
                children: [BoneCard(height: 120), BoneCard(height: 120)],
              );
            }
            if (templates.isEmpty) {
              return const Text('There are no templates yet.', style: muted);
            }
            return Column(
              spacing: 10,
              children: [
                for (final template in templates)
                  _TemplateCard(
                    template,
                    onTap: () => Navigator.pop(context, template),
                  ),
              ],
            );
          },
        ),
        const SectionTitle('My projects'),
        if (projects.isEmpty)
          const Text(
            'Nothing saved yet. Press Save to keep your code here, on this '
            'device.',
            style: muted,
          ),
        for (final (index, project) in projects.indexed)
          ResultRow(
            title: project.name,
            subtitle: formatDate(project.updated),
            isFirst: index == 0,
            trailing: Wrap(
              spacing: 8,
              children: [
                AppButton(
                  'Open',
                  small: true,
                  onPressed: () => Navigator.pop(context, project),
                ),
                AppButton(
                  'Delete',
                  kind: ButtonKind.danger,
                  small: true,
                  onPressed: () => _delete(project),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard(this.template, {required this.onTap});

  final PlaygroundTemplate template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: template.tone.color,
    borderRadius: BorderRadius.circular(AppRadius.normal),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 120),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              template.name,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 18,
                fontFamily: fontOf(FontWeight.w600),
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              template.about,
              style: const TextStyle(color: AppColors.ink, fontSize: 14),
            ),
          ],
        ),
      ),
    ),
  );
}
