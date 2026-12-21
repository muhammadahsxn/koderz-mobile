/// The tables of the admin page. A wide table can be scrolled sideways.
library;

import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../widgets/sideways_scroll.dart';

class AdminTable extends StatelessWidget {
  const AdminTable({super.key, required this.head, required this.rows});

  final List<String> head;
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) => SidewaysScroll(
      showBar: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: space.maxWidth),
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: const TableBorder(
            horizontalInside: BorderSide(color: AppColors.sand),
          ),
          children: [
            TableRow(
              children: [
                for (final label in head)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                        fontFamily: fontOf(FontWeight.w600),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            for (final row in rows)
              TableRow(
                children: [
                  for (final cell in row)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: 1,
                        heightFactor: 1,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 230),
                          child: DefaultTextStyle.merge(
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 14,
                            ),
                            child: cell,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}

/// The title of a white box, with something at the end of the line.
class PanelTitle extends StatelessWidget {
  const PanelTitle(this.title, {super.key, this.end});

  final String title;
  final Widget? end;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        ?end,
      ],
    ),
  );
}
