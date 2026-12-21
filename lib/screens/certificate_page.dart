/// The certificate of a finished course, also as a PDF. The server decides
/// whether it is earned: every lesson done, and at least 70% on the quiz.
library;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../config/tones.dart';
import '../models/dashboard.dart';
import '../navigation.dart';
import '../services/api_client.dart';
import '../state/auth_controller.dart';
import '../utils/format.dart';
import '../widgets/app_button.dart';
import '../widgets/app_page.dart';
import '../widgets/form.dart';
import '../widgets/page_loader.dart';
import '../widgets/skeleton.dart';
import '../widgets/toast.dart';
import 'courses/course_page.dart';

class CertificatePage extends StatelessWidget {
  const CertificatePage(this.courseId, {super.key});

  final int courseId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AuthController>().api;
    return AppPage(
      active: AppTab.home,
      children: [
        PageLoader(
          load: () async {
            final data = Dashboard.fromJson(await api.get('/dashboard'));
            final course = data.courses
                .where((course) => course.id == courseId)
                .firstOrNull;
            if (course == null) throw const ApiException('Course not found.');
            return (data.fullName.trim(), course);
          },
          skeleton: const Skeleton(children: [Bone.block(380)]),
          builder: (context, loaded, _) {
            final (name, course) = loaded;
            final date = course.certificateDate;
            return date == null
                ? EmptyState(
                    title: 'Not earned yet',
                    text:
                        'You need every ${course.title} lesson and at least 70% '
                        'on the quiz. So far: ${course.completedCount} of '
                        '${course.lessonCount} lessons, best quiz '
                        '${course.bestQuizScore ?? 0}%.',
                    action: AppButton(
                      'Go to the course',
                      onPressed: () => openPage(CoursePage(course.id)),
                    ),
                  )
                : _Certificate(name, course, date);
          },
        ),
      ],
    );
  }
}

class _Certificate extends StatelessWidget {
  const _Certificate(this.name, this.course, this.date);

  final String name;
  final CourseProgress course;
  final DateTime date;

  Future<void> _print() async {
    try {
      await Printing.layoutPdf(
        name: '${course.title} certificate',
        format: PdfPageFormat.a4.landscape,
        onLayout: (_) => _makePdf(name, course, date),
      );
    } catch (error) {
      debugPrint('Could not print the certificate: $error');
      showToast('The certificate could not be printed.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const line = TextStyle(fontSize: 18);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton('Print or save as PDF', onPressed: _print),
            AppButton(
              'Back to dashboard',
              kind: ButtonKind.outline,
              onPressed: () => openTab(AppTab.home),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (name.isEmpty) ...[
          const ErrorAlert(
            'Add your name on your profile first, so it appears here.',
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              'My profile',
              kind: ButtonKind.outline,
              small: true,
              onPressed: () => openTab(AppTab.profile),
            ),
          ),
          const SizedBox(height: 18),
        ],
        Container(
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.large),
            border: Border.all(width: 18, color: Tone.of(course.slug).color),
          ),
          child: DefaultTextStyle.merge(
            textAlign: TextAlign.center,
            child: Column(
              spacing: 14,
              children: [
                const Logo(),
                const Text('This certifies that', style: line),
                Text(
                  name.isEmpty ? 'Your name' : name,
                  style: text.headlineLarge,
                ),
                Text(
                  'finished all ${course.lessonCount} lessons of the',
                  style: line,
                ),
                Text(
                  '${course.title} course',
                  style: text.titleLarge?.copyWith(fontSize: 30),
                ),
                Text(
                  'with a best quiz score of ${course.bestQuizScore}%.',
                  style: line,
                ),
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.only(top: 10),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.ink)),
                  ),
                  child: Text(formatDate(date), style: line),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Future<Uint8List> _makePdf(
  String name,
  CourseProgress course,
  DateTime date,
) async {
  // The fonts come from the internet. Arabic letters are for names in Urdu.
  final (regular, medium, bold, arabic) = await (
    PdfGoogleFonts.dMSansRegular(),
    PdfGoogleFonts.dMSansMedium(),
    PdfGoogleFonts.dMSansBold(),
    PdfGoogleFonts.notoNaskhArabicRegular(),
  ).wait;
  PdfColor color(Color color) => PdfColor.fromInt(color.toARGB32());
  pw.Widget line(String text, {double size = 18, pw.Font? font}) => pw.Text(
    text,
    textAlign: pw.TextAlign.center,
    textDirection: RegExp(r'[\u0600-\u06FF]').hasMatch(text)
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr,
    style: pw.TextStyle(
      font: font ?? regular,
      fontFallback: [arabic],
      fontSize: size,
      color: color(font == null ? AppColors.text : AppColors.ink),
    ),
  );

  final document = pw.Document()
    ..addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(10 * PdfPageFormat.mm),
        build: (_) => pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(40),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            borderRadius: pw.BorderRadius.circular(AppRadius.large),
            border: pw.Border.all(
              width: 18,
              color: color(Tone.of(course.slug).color),
            ),
          ),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              line('Koderz', size: 24, font: bold),
              pw.SizedBox(height: 14),
              line('This certifies that'),
              pw.SizedBox(height: 14),
              line(name.isEmpty ? 'Your name' : name, size: 48, font: medium),
              pw.SizedBox(height: 14),
              line('finished all ${course.lessonCount} lessons of the'),
              pw.SizedBox(height: 14),
              line('${course.title} course', size: 30, font: medium),
              pw.SizedBox(height: 14),
              line('with a best quiz score of ${course.bestQuizScore}%.'),
              pw.SizedBox(height: 30),
              pw.Container(
                padding: const pw.EdgeInsets.only(top: 10),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    top: pw.BorderSide(color: color(AppColors.ink)),
                  ),
                ),
                child: line(formatDate(date)),
              ),
            ],
          ),
        ),
      ),
    );
  return document.save();
}
