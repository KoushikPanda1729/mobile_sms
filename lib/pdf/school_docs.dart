import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../data/mock_data.dart';
import '../models/models.dart';

// The school's printed mark sheet and admit card, drawn the same way as the web admin's (frontend/src/lib/scorecards.ts and
// admit-card.ts): cream paper with the printed border, the school heading picture, red and navy lettering.
// The same PDF is shown in the app and shared, so what the parent sees is what gets printed.

const _estd = '1995';
const _regNo = 'S/RC/2015/3';
const _udise = '19182104202';
const _place = 'Vill- Sangrampur, West Bengal, 743355';
const _phone = '03212 255 118';
const _principal = 'Deb Kumar Banerjee';

Future<pw.MemoryImage> _img(String name) async => pw.MemoryImage((await rootBundle.load('assets/doc/$name')).buffer.asUint8List());

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
String _two(int n) => n.toString().padLeft(2, '0');

String _grade(int pct) => pct >= 90 ? 'A+' : pct >= 80 ? 'A' : pct >= 70 ? 'B+' : pct >= 60 ? 'B' : pct >= 50 ? 'C' : pct >= 33 ? 'D' : 'F';
String _division(double pct) => pct >= 75 ? 'Distinction' : pct >= 60 ? 'First Division' : pct >= 45 ? 'Second Division' : pct >= 33 ? 'Third Division' : '-';

/// Which of the sheet's columns an exam's marks go into: 1st Terminal, 2nd Terminal, or the 3rd Terminal group (3rd term and annual).
int _termIndex(String exam) {
  if (RegExp(r'annual|final', caseSensitive: false).hasMatch(exam)) return 3;
  if (RegExp(r'3rd|third', caseSensitive: false).hasMatch(exam)) return 2;
  if (RegExp(r'half|2nd|second', caseSensitive: false).hasMatch(exam)) return 1;
  return 0;
}

/// "Half Yearly Exam 2026" -> "Half Yearly Examination 2026": any year or "Exam" already in the name is dropped first so nothing repeats.
String _examLine(String exam) {
  final base = exam.replaceAll(RegExp(r'\b(19|20)\d{2}\b'), '').replaceAll(RegExp(r'\bexam(ination)?\b', caseSensitive: false), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  return [if (base.isNotEmpty) base, 'Examination', '${DateTime.now().year}'].join(' ');
}

// ───────────────────────── Mark sheet ─────────────────────────

Future<pw.Document> buildReportCard(Student student) async {
  const red = PdfColor.fromInt(0xFFB3172A);
  const navy = PdfColor.fromInt(0xFF1D2A8C);
  const cream = PdfColor.fromInt(0xFFFDF3D6);
  final frame = await _img('marksheet-a4-maroon.png');
  final seal = await _img('school-seal-maroon.png');
  final heading = await _img('school-heading-maroon.png');
  final times = pw.Font.times(), timesBold = pw.Font.timesBold(), timesItalic = pw.Font.timesItalic(), timesBoldItalic = pw.Font.timesBoldItalic();
  final sans = pw.Font.helveticaBold();

  final marks = kExamResults[student.id] ?? const <SubjectMark>[];
  final total = marks.fold<int>(0, (s, m) => s + m.marks);
  final full = marks.fold<int>(0, (s, m) => s + m.maxMarks);
  final pct = full == 0 ? 0.0 : total / full * 100;
  final passed = marks.isNotEmpty && marks.every((m) => m.maxMarks == 0 || m.marks * 100 / m.maxMarks >= 33);
  final examName = kExamResultName.isEmpty ? 'Half Yearly' : kExamResultName;
  final idx = _termIndex(examName);
  // Position of this exam's "obtained" cell among the eight data columns: t1, t2, S/V, P/V, Practical, Total, Highest, Position.
  final col = [0, 1, 5, 5][idx];
  final now = DateTime.now();

  // Column widths in tenths of a percent: subject, then the eight data columns.
  const flex = [230, 120, 120, 80, 80, 90, 90, 90, 100];
  const line = 1.1;
  // One subject size for every row, small enough that the longest name fits.
  final longest = marks.fold<int>(0, (n, m) => m.subject.length > n ? m.subject.length : n);
  final subjectSize = (190 / (longest < 1 ? 1 : longest)).clamp(9.5, 12.5).toDouble();
  final rh = marks.length <= 6 ? 34.0 : marks.length <= 9 ? 27.0 : 21.0;

  pw.Widget cell(int i, pw.Widget child, {double? h, pw.Alignment a = pw.Alignment.center, bool right = true, bool bottom = true, int span = 1}) {
    final f = [for (var k = i; k < i + span; k++) flex[k]].reduce((a, b) => a + b);
    return pw.Expanded(
      flex: f,
      child: pw.Container(
        height: h,
        alignment: a,
        padding: const pw.EdgeInsets.symmetric(horizontal: 3),
        decoration: pw.BoxDecoration(border: pw.Border(right: right ? const pw.BorderSide(color: red, width: line) : pw.BorderSide.none, bottom: bottom ? const pw.BorderSide(color: red, width: line) : pw.BorderSide.none)),
        child: child,
      ),
    );
  }

  pw.Widget head(String t, {double size = 8.5}) => pw.Text(t, textAlign: pw.TextAlign.center, style: pw.TextStyle(font: times, fontSize: size, color: navy, lineSpacing: 0));

  // Three header rows. SUBJECT, Highest Marks and Position span all three; the 3rd Terminal group spans four columns.
  const hh = 17.0;
  final header = pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
    cell(0, pw.Text('SUBJECT', style: pw.TextStyle(font: times, fontSize: 12, color: navy)), h: hh * 3),
    pw.Expanded(
      flex: flex[1],
      child: pw.Column(children: [
        pw.Row(children: [cell(1, head('1st Terminal', size: 9.5), h: hh)]),
        pw.Row(children: [cell(1, head('Full Marks - 50/100', size: 6.2), h: hh)]),
        pw.Row(children: [cell(1, head('Marks Obtained', size: 6.8), h: hh)]),
      ]),
    ),
    pw.Expanded(
      flex: flex[2],
      child: pw.Column(children: [
        pw.Row(children: [cell(2, head('2nd Terminal', size: 9.5), h: hh)]),
        pw.Row(children: [cell(2, head('Full Marks - 50/100', size: 6.2), h: hh)]),
        pw.Row(children: [cell(2, head('Marks Obtained', size: 6.8), h: hh)]),
      ]),
    ),
    pw.Expanded(
      flex: flex[3] + flex[4] + flex[5] + flex[6],
      child: pw.Column(children: [
        pw.Row(children: [cell(3, head('3rd Terminal', size: 9.5), h: hh, span: 4)]),
        pw.Row(children: [cell(3, head('Full Marks - 40/90   Oral - 10/Practical - 20', size: 6.2), h: hh, span: 4)]),
        pw.Row(children: [cell(3, head('S/V', size: 7.5), h: hh), cell(4, head('P/V', size: 7.5), h: hh), cell(5, head('Practical', size: 7.5), h: hh), cell(6, head('Total\nMarks', size: 7.5), h: hh)]),
      ]),
    ),
    cell(7, head('Highest\nMarks', size: 8), h: hh * 3),
    cell(8, head('Position', size: 8), h: hh * 3, right: false),
  ]);

  pw.Widget bodyRow(String subject, List<String> data, {bool totalRow = false}) => pw.Row(children: [
        cell(0, pw.Text(subject, maxLines: 1, style: pw.TextStyle(font: totalRow ? timesBold : times, fontSize: subjectSize, color: totalRow ? red : navy)), h: rh, a: totalRow ? pw.Alignment.center : pw.Alignment.centerLeft),
        for (var k = 0; k < 8; k++) cell(k + 1, pw.Text(data[k], style: pw.TextStyle(font: timesBold, fontSize: 11, color: totalRow ? red : navy)), h: rh, right: k < 7),
      ]);

  List<String> cellsFor(String? subject) {
    final c = List.filled(8, '');
    if (marks.isEmpty) return c;
    c[col] = subject == null ? '$total' : '${marks.firstWhere((m) => m.subject == subject).marks}';
    return c;
  }

  pw.Widget label(String t) => pw.Padding(padding: const pw.EdgeInsets.only(top: 4), child: pw.Text(t.toUpperCase(), style: pw.TextStyle(font: times, fontSize: 10.5, color: red)));
  pw.Widget value(String t) => pw.Text(t.isEmpty ? ' ' : t, maxLines: 1, style: pw.TextStyle(font: times, fontSize: t.length > 24 ? 14 : 17, color: navy));

  final doc = pw.Document();
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: pw.EdgeInsets.zero,
    build: (_) => pw.Stack(children: [
      pw.Positioned.fill(child: pw.Container(color: cream)),
      pw.Positioned.fill(child: pw.Image(frame, fit: pw.BoxFit.fill)),
      pw.Center(child: pw.Opacity(opacity: 0.12, child: pw.Image(seal, width: 340))),
      pw.Padding(
        padding: const pw.EdgeInsets.fromLTRB(46, 40, 46, 40),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
          pw.Center(child: pw.Image(heading, width: 440)),
          pw.SizedBox(height: 2),
          pw.Text('Estd.: $_estd - Registration No: $_regNo, U-DISE Code: $_udise\n$_place', textAlign: pw.TextAlign.center, style: pw.TextStyle(font: sans, fontSize: 9.5, color: red, lineSpacing: 2)),
          pw.Container(margin: const pw.EdgeInsets.only(top: 6, bottom: 4), height: 1.1, color: red),
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(left: 78),
                child: pw.Column(children: [
                  pw.Text('Mark Sheet', style: pw.TextStyle(font: timesBold, fontSize: 25, color: red)),
                  pw.Text(_examLine(examName), style: pw.TextStyle(font: timesItalic, fontSize: 14, color: const PdfColor.fromInt(0xFF7A1A55))),
                ]),
              ),
            ),
            pw.Container(
              width: 78,
              height: 88,
              margin: const pw.EdgeInsets.only(top: 22),
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(color: const PdfColor.fromInt(0xFFE9E2CF), border: pw.Border.all(color: const PdfColor.fromInt(0xFF777777), width: 0.8)),
              child: pw.Text('Photo', style: const pw.TextStyle(fontSize: 8, color: PdfColor.fromInt(0xFF777777))),
            ),
          ]),
          pw.SizedBox(height: 4),
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Expanded(flex: 10, child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [label('Student Name'), value(student.name), label("Father's Name"), value(student.fatherName)])),
            pw.Expanded(flex: 8, child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [label('Class & Section'), value('${student.className} - ${student.section}'), label('Roll No.'), value('${student.rollNo}')])),
          ]),
          pw.SizedBox(height: 8),
          pw.Container(
            decoration: pw.BoxDecoration(border: pw.Border.all(color: red, width: 1.4)),
            child: pw.Column(children: [
              header,
              for (final m in marks) bodyRow(m.subject, cellsFor(m.subject)),
              bodyRow('Total Marks', cellsFor(null), totalRow: true),
            ]),
          ),
          if (marks.isEmpty) pw.Padding(padding: const pw.EdgeInsets.only(top: 10), child: pw.Text('Marks are not published yet.', style: pw.TextStyle(font: timesItalic, fontSize: 12, color: navy))),
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 12),
            padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
            decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: red, width: 1.1), bottom: pw.BorderSide(color: red, width: 1.1))),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              for (final (k, v) in [('Percentage: ', '${pct.toStringAsFixed(1)}%'), ('Grade: ', _grade(pct.round())), ('Division: ', _division(pct)), ('Result: ', marks.isEmpty ? '-' : passed ? 'Pass' : 'Fail')])
                pw.RichText(text: pw.TextSpan(children: [pw.TextSpan(text: k, style: pw.TextStyle(font: times, fontSize: 13, color: red)), pw.TextSpan(text: v, style: pw.TextStyle(font: timesBold, fontSize: 13, color: navy))])),
            ]),
          ),
          pw.Spacer(),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('Issued on: ${_two(now.day)} ${_months[now.month - 1]} ${now.year}', style: pw.TextStyle(font: times, fontSize: 12, color: navy)),
            pw.Container(
              width: 140,
              padding: const pw.EdgeInsets.only(top: 3),
              decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: red, width: 1.1))),
              child: pw.Center(child: pw.Text('Head Master', style: pw.TextStyle(font: timesBoldItalic, fontSize: 15, color: const PdfColor.fromInt(0xFFB0143A)))),
            ),
          ]),
          pw.SizedBox(height: 22),
        ]),
      ),
    ]),
  ));
  return doc;
}

// ───────────────────────── Admit card ─────────────────────────

Future<pw.Document> buildAdmitCard(Student student, String examName) async {
  const navy = PdfColor.fromInt(0xFF1C2F73);
  const dark = PdfColor.fromInt(0xFF14224F);
  const cream = PdfColor.fromInt(0xFFFBF6E6);
  final frame = await _img('admit-card.png');
  final heading = await _img('admit-heading.png');
  final logo = await _img('school-logo-blue.png');
  final times = pw.Font.times(), timesBold = pw.Font.timesBold(), timesBoldItalic = pw.Font.timesBoldItalic();
  final sans = pw.Font.helveticaBold();

  final rows = kExamRoutine.where((r) => r.examName == examName).toList()..sort((a, b) => parseDMY(a.date).compareTo(parseDMY(b.date)));
  final now = DateTime.now();
  final year = now.year;
  final cleanExam = examName.replaceAll(RegExp(r'\s*\b(19|20)\d{2}\s*$'), '');
  // The web card is 755 x 541.5 px: the page has the same shape.
  const pageW = 595.0;
  final fmt = PdfPageFormat(pageW, pageW * 541.5 / 755, marginAll: 0);
  const k = pageW / 755; // px -> pt

  pw.Widget th(String t) => pw.Container(
        alignment: pw.Alignment.center,
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFBCD5EE), border: pw.Border(right: pw.BorderSide(color: dark, width: 1.1), bottom: pw.BorderSide(color: dark, width: 1.1))),
        child: pw.Text(t.toUpperCase(), textAlign: pw.TextAlign.center, style: pw.TextStyle(font: sans, fontSize: 7.5, color: const PdfColor.fromInt(0xFF0A0F24))),
      );
  pw.Widget td(String t, {bool last = false}) => pw.Container(
        alignment: pw.Alignment.center,
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        decoration: pw.BoxDecoration(border: pw.Border(right: last ? pw.BorderSide.none : const pw.BorderSide(color: dark, width: 1.1), bottom: const pw.BorderSide(color: dark, width: 1.1))),
        child: pw.Text(t, style: pw.TextStyle(font: sans, fontSize: 8, color: const PdfColor.fromInt(0xFF0A0F24))),
      );

  const widths = {0: pw.FractionColumnWidth(.05), 1: pw.FractionColumnWidth(.21), 2: pw.FractionColumnWidth(.10), 3: pw.FractionColumnWidth(.13), 4: pw.FractionColumnWidth(.12), 5: pw.FractionColumnWidth(.24), 6: pw.FractionColumnWidth(.15)};

  pw.Widget info(String l, String v) => pw.RichText(text: pw.TextSpan(children: [pw.TextSpan(text: '$l: ', style: pw.TextStyle(font: times, fontSize: 12)), pw.TextSpan(text: v.toUpperCase(), style: pw.TextStyle(font: timesBold, fontSize: 11))]));

  final doc = pw.Document();
  doc.addPage(pw.Page(
    pageFormat: fmt,
    margin: pw.EdgeInsets.zero,
    build: (_) => pw.Stack(children: [
      pw.Positioned.fill(child: pw.Container(color: cream)),
      pw.Positioned.fill(child: pw.Image(frame, fit: pw.BoxFit.fill)),
      pw.Center(child: pw.Opacity(opacity: 0.1, child: pw.Image(logo, width: 300 * k))),
      pw.Padding(
        padding: pw.EdgeInsets.fromLTRB(30 * k, 21 * k, 30 * k, 16 * k),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
          pw.SizedBox(
            height: 120 * k,
            child: pw.Stack(children: [
              pw.Positioned(right: 0, top: 0, child: pw.Text('Ph. No.: $_phone', style: pw.TextStyle(font: times, fontSize: 8.5))),
              pw.Positioned(left: 2, top: 4, child: pw.Image(logo, width: 78 * k, height: 78 * k)),
              pw.Positioned(left: 90 * k, top: 14 * k, child: pw.Image(heading, width: (755 - 60 - 96) * k)),
              pw.Positioned(left: 0, right: 0, top: 88 * k, child: pw.Center(child: pw.Padding(padding: pw.EdgeInsets.only(left: 70 * k), child: pw.Text('Estd.: $_estd', style: pw.TextStyle(font: timesBold, fontSize: 11, color: navy))))),
            ]),
          ),
          pw.Text('Registration No: $_regNo, U-DISE Code: $_udise', textAlign: pw.TextAlign.center, style: pw.TextStyle(font: timesBold, fontSize: 11)),
          pw.Text(_place, textAlign: pw.TextAlign.center, style: pw.TextStyle(font: timesBold, fontSize: 10)),
          pw.SizedBox(height: 5),
          pw.Text('ADMIT CARD', textAlign: pw.TextAlign.center, style: pw.TextStyle(font: timesBold, fontSize: 14, color: navy)),
          pw.Text('$cleanExam $year', textAlign: pw.TextAlign.center, style: pw.TextStyle(font: timesBold, fontSize: 12, color: navy)),
          pw.SizedBox(height: 4),
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              info('Student Name', student.name),
              info('Class', student.className),
              info('Section', student.section),
              info('Father Name', student.fatherName),
            ])),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('Room No.: ______', style: pw.TextStyle(font: times, fontSize: 12)),
              info('Roll No.', '${student.rollNo}'),
            ]),
            pw.SizedBox(width: 10),
            pw.Container(
              width: 70,
              height: 78,
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(color: const PdfColor.fromInt(0xFFCFE0F7), border: pw.Border.all(color: navy, width: 1)),
              child: pw.Text('Photo', style: const pw.TextStyle(fontSize: 7, color: PdfColor.fromInt(0xFF666677))),
            ),
          ]),
          pw.SizedBox(height: 4),
          pw.Container(
            decoration: pw.BoxDecoration(border: pw.Border.all(color: dark, width: 1.5)),
            child: pw.Table(
              columnWidths: widths,
              children: [
                pw.TableRow(children: [th('SL.'), th('Subject'), th('Type'), th('Date'), th('Days'), th('Time'), th('Sig. of the Invigilator')]),
                for (var i = 0; i < rows.length; i++)
                  () {
                    final d = parseDMY(rows[i].date);
                    return pw.TableRow(children: [td('${i + 1}'), td(rows[i].subject), td('Written'), td('${_two(d.day)}/${_two(d.month)}/${d.year}'), td(_days[d.weekday - 1]), td(rows[i].time), td('', last: true)]);
                  }(),
              ],
            ),
          ),
          pw.Spacer(),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('Date of Issue: ${_two(now.day)}-${_two(now.month)}-${now.year}', style: pw.TextStyle(font: times, fontSize: 10)),
            pw.SizedBox(
              width: 130,
              child: pw.Column(children: [
                pw.Text(_principal, style: pw.TextStyle(font: timesBoldItalic, fontSize: 14, color: const PdfColor.fromInt(0xFF0F1B4C))),
                pw.Container(height: 1.1, color: PdfColors.black),
                pw.Text('Principal Signature', style: pw.TextStyle(font: pw.Font.timesItalic(), fontSize: 10)),
              ]),
            ),
          ]),
        ]),
      ),
    ]),
  ));
  return doc;
}
