import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../data/mock_data.dart';
import '../models/models.dart';

// PDFs the parent can save or share: fee receipt, report card, admit card.
// The PDF font is the app font, which has no rupee sign, so amounts are written "Rs.".

const _school = 'SAPTAGRAM KISHALAYA MISSION';
const _place = 'Usthi, 24 Parganas (S)';
const _ink = PdfColor.fromInt(0xFF1B2133);
const _muted = PdfColor.fromInt(0xFF6B7285);
const _line = PdfColor.fromInt(0xFFD5D9E4);
const _brand = PdfColor.fromInt(0xFF4F46E5);

Future<pw.Document> _newDoc() async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf'));
  return pw.Document(theme: pw.ThemeData.withFont(base: regular, bold: bold));
}

Future<pw.Widget> _header(String title, {String? subtitle}) async {
  final logo = pw.MemoryImage((await rootBundle.load('assets/logo.png')).buffer.asUint8List());
  return pw.Column(children: [
    pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
      pw.ClipOval(child: pw.Image(logo, width: 46, height: 46)),
      pw.SizedBox(width: 12),
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(_school, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16, color: _ink)),
        pw.Text(_place, style: const pw.TextStyle(fontSize: 10, color: _muted)),
      ]),
    ]),
    pw.SizedBox(height: 10),
    pw.Divider(color: _brand, thickness: 1.4),
    pw.SizedBox(height: 4),
    pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13, letterSpacing: 1.2, color: _brand)),
    if (subtitle != null) pw.Text(subtitle, style: const pw.TextStyle(fontSize: 10, color: _muted)),
    pw.SizedBox(height: 14),
  ]);
}

pw.Widget _kv(String k, String v) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(width: 120, child: pw.Text(k, style: const pw.TextStyle(fontSize: 10, color: _muted))),
        pw.Expanded(child: pw.Text(v, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _ink))),
      ]),
    );

pw.Widget _table(List<String> head, List<List<String>> rows, {List<int> rightCols = const []}) {
  pw.Widget cell(String t, int col, {bool header = false}) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        alignment: rightCols.contains(col) ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        child: pw.Text(t, style: pw.TextStyle(fontSize: 10, fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal, color: header ? PdfColors.white : _ink)),
      );
  return pw.Table(
    border: pw.TableBorder.all(color: _line, width: 0.6),
    children: [
      pw.TableRow(decoration: const pw.BoxDecoration(color: _brand), children: [for (var i = 0; i < head.length; i++) cell(head[i], i, header: true)]),
      for (final r in rows) pw.TableRow(children: [for (var i = 0; i < r.length; i++) cell(r[i], i)]),
    ],
  );
}

String _rs(int n) => 'Rs. $n';

Future<void> _share(pw.Document doc, String fileName) async => Printing.sharePdf(bytes: await doc.save(), filename: fileName);

/// Receipt for one payment on a fee bill.
Future<pw.Document> buildFeeReceipt(FeeRecord record, FeePayment payment, Student student) async {
  final doc = await _newDoc();
  final header = await _header('FEE RECEIPT', subtitle: 'Receipt No. ${payment.receiptNo}');
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a5,
    margin: const pw.EdgeInsets.all(28),
    build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      header,
      _kv('Student', student.name),
      _kv('Class', '${student.className} - ${student.section}'),
      _kv('Admission No.', student.admissionNo),
      _kv('Date paid', payment.paidOn),
      _kv('Payment mode', payment.mode),
      pw.SizedBox(height: 12),
      _table(['Fee head', 'Amount'], [for (final i in record.items) [i.feeHead, _rs(i.amount)]], rightCols: [1]),
      pw.SizedBox(height: 10),
      if (record.discount > 0) _kv('Discount', '- ${_rs(record.discount)}'),
      _kv('Bill total', _rs(record.amount)),
      _kv('Paid in this receipt', _rs(payment.amount)),
      _kv('Total paid so far', _rs(record.paid)),
      _kv('Balance due', _rs(record.due)),
      pw.Spacer(),
      pw.Text('This is a computer generated receipt.', style: const pw.TextStyle(fontSize: 8, color: _muted)),
    ]),
  ));
  return doc;
}

Future<void> shareFeeReceipt(FeeRecord record, FeePayment payment, Student student) async =>
    _share(await buildFeeReceipt(record, payment, student), 'Receipt-${payment.receiptNo}.pdf');

String _remark(int pct) {
  if (pct >= 90) return 'Excellent performance this term. Keep up the great work!';
  if (pct >= 75) return 'Very good performance this term. A little more focus on weaker subjects will help.';
  if (pct >= 60) return 'Good performance overall, with clear room to improve.';
  return 'Needs improvement - extra practice at home is recommended.';
}

/// The student's report card: details, term attendance and marks of the latest exam.
Future<pw.Document> buildReportCard(Student student) async {
  final doc = await _newDoc();
  final marks = kExamResults[student.id] ?? const <SubjectMark>[];
  final total = marks.fold<int>(0, (s, m) => s + m.marks);
  final maxTotal = marks.fold<int>(0, (s, m) => s + m.maxMarks);
  final pct = maxTotal == 0 ? 0 : ((total / maxTotal) * 100).round();

  final year = kToday.month >= 4 ? kToday.year : kToday.year - 1;
  (int present, int total) term(int from, int to) {
    final days = kSeedAttendance.where((d) {
      final date = parseDMY(d.date);
      return date.year == year && date.month >= from && date.month <= to;
    }).toList();
    return (days.where((d) => d.presentRollNos.contains(student.rollNo)).length, days.length);
  }

  final t1 = term(4, 6), t2 = term(7, 9);
  final header = await _header('ACADEMIC REPORT CARD', subtitle: 'Session $year - ${(year + 1) % 100}');
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      header,
      _kv('Student', student.name),
      _kv('Class', '${student.className} - ${student.section}   (Roll ${student.rollNo})'),
      _kv('Admission No.', student.admissionNo),
      _kv('Date of birth', student.dob),
      _kv("Father's name", student.fatherName),
      _kv("Mother's name", student.motherName),
      pw.SizedBox(height: 14),
      pw.Text('ATTENDANCE', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: _brand)),
      pw.SizedBox(height: 4),
      _table(['Term', 'Present', 'Working days'], [
        ['Term I (Apr - Jun)', '${t1.$1}', '${t1.$2}'],
        ['Term II (Jul - Sep)', '${t2.$1}', '${t2.$2}'],
      ], rightCols: [1, 2]),
      pw.SizedBox(height: 14),
      pw.Text('ACADEMIC PERFORMANCE${kExamResultName.isEmpty ? '' : ' - $kExamResultName'}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: _brand)),
      pw.SizedBox(height: 4),
      if (marks.isEmpty)
        pw.Text('Marks are not published yet.', style: const pw.TextStyle(fontSize: 10, color: _muted))
      else
        _table(['Subject', 'Marks', 'Full marks'], [
          for (final m in marks) [m.subject, '${m.marks}', '${m.maxMarks}'],
          ['Total', '$total', '$maxTotal'],
          ['Percentage', '$pct%', ''],
        ], rightCols: [1, 2]),
      pw.SizedBox(height: 14),
      pw.Text("TEACHER'S REMARKS", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: _brand)),
      pw.SizedBox(height: 4),
      pw.Text(marks.isEmpty ? '-' : _remark(pct), style: pw.TextStyle(fontSize: 11, color: _ink)),
    ]),
  ));
  return doc;
}

Future<void> shareReportCard(Student student) async => _share(await buildReportCard(student), 'Report-Card-${student.name.replaceAll(' ', '-')}.pdf');

/// Admit card for one exam: student details plus that exam's subject dates and times.
Future<pw.Document> buildAdmitCard(Student student, String examName) async {
  final doc = await _newDoc();
  final rows = kExamRoutine.where((r) => r.examName == examName).toList()..sort((a, b) => parseDMY(a.date).compareTo(parseDMY(b.date)));
  final header = await _header('ADMIT CARD', subtitle: examName);
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a5.landscape,
    margin: const pw.EdgeInsets.all(28),
    build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      header,
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(child: pw.Column(children: [
          _kv('Student', student.name),
          _kv('Class', '${student.className} - ${student.section}'),
        ])),
        pw.Expanded(child: pw.Column(children: [
          _kv('Roll No.', '${student.rollNo}'),
          _kv('Admission No.', student.admissionNo),
        ])),
      ]),
      pw.SizedBox(height: 10),
      _table(['Date', 'Subject', 'Time'], [for (final r in rows) [r.date, r.subject, r.time]]),
      pw.Spacer(),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text('Class teacher', style: const pw.TextStyle(fontSize: 9, color: _muted)),
        pw.Text('Principal', style: const pw.TextStyle(fontSize: 9, color: _muted)),
      ]),
    ]),
  ));
  return doc;
}

Future<void> shareAdmitCard(Student student, String examName) async =>
    _share(await buildAdmitCard(student, examName), 'Admit-Card-${student.name.replaceAll(' ', '-')}.pdf');
