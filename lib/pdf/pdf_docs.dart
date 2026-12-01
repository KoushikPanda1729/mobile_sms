import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';
import 'school_docs.dart';
export 'school_docs.dart' show buildReportCard, buildAdmitCard;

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

Future<void> shareReportCard(Student student) async => _share(await buildReportCard(student), 'Report-Card-${student.name.replaceAll(' ', '-')}.pdf');

Future<void> shareAdmitCard(Student student, String examName) async =>
    _share(await buildAdmitCard(student, examName), 'Admit-Card-${student.name.replaceAll(' ', '-')}.pdf');
