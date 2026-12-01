import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../pdf/pdf_docs.dart';

String _performanceRemark(int pct) {
  if (pct >= 90) return 'Excellent performance this term. Keep up the great work!';
  if (pct >= 75) return 'Very good performance this term. A little more focus on weaker subjects will help.';
  if (pct >= 60) return 'Good performance overall, with clear room to improve.';
  return 'Needs improvement — extra practice at home is recommended.';
}

class ReportCardScreen extends StatelessWidget {
  final Student student;
  const ReportCardScreen({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final ink = const Color(0xFF2A2D2A);
    final marks = kExamResults[student.id] ?? const <SubjectMark>[];
    final total = marks.fold<int>(0, (sum, m) => sum + m.marks);
    final maxTotal = marks.fold<int>(0, (sum, m) => sum + m.maxMarks);
    final pct = maxTotal == 0 ? 0 : ((total / maxTotal) * 100).round();

    final attendance = kSeedAttendance;
    int daysIn(int fromMonth, int toMonth) => attendance
        .where((d) {
          final date = parseDMY(d.date);
          return date.year == 2026 && date.month >= fromMonth && date.month <= toMonth;
        })
        .length;
    int presentIn(int fromMonth, int toMonth) => attendance
        .where((d) {
          final date = parseDMY(d.date);
          return date.year == 2026 && date.month >= fromMonth && date.month <= toMonth && d.presentRollNos.contains(student.rollNo);
        })
        .length;

    final termI = (label: 'Term I (Apr - Jun)', present: presentIn(4, 6), total: daysIn(4, 6));
    final termII = (label: 'Term II (Jul - Sep)', present: presentIn(7, 9), total: daysIn(7, 9));

    return Scaffold(
      backgroundColor: const Color(0xFFEDEDE8),
      appBar: AppBar(
        title: const Text('Report Card'),
        actions: [
          IconButton(
            tooltip: 'Download PDF',
            icon: const Icon(Icons.download_outlined),
            onPressed: () => shareReportCard(student).catchError((e) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not make the PDF: $e')));
            }),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFFFEFA),
              border: Border.all(color: ink.withValues(alpha: 0.7), width: 1.4),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Container(
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
              decoration: BoxDecoration(border: Border.all(color: ink.withValues(alpha: 0.25), width: 0.8)),
              child: Column(
                children: [
                  ClipOval(child: Image.asset('assets/logo.png', width: 56, height: 56, fit: BoxFit.cover)),
                  const SizedBox(height: 8),
                  Text('SAPTAGRAM KISHALAYA MISSION', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.6, color: ink)),
                  const SizedBox(height: 2),
                  Text('Usthi, 24 Parganas (S)', style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.65))),
                  const SizedBox(height: 10),
                  Container(height: 1.2, color: ink.withValues(alpha: 0.5)),
                  const SizedBox(height: 10),
                  Text('ACADEMIC REPORT CARD', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.2, color: ink.withValues(alpha: 0.8))),
                  Text('Session 2026 - 27', style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.55))),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Text(student.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: ink)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('${student.className} - ${student.section} · Admission No. ${student.admissionNo}', style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.6))),
                  ),
                  const SizedBox(height: 16),
                  _FormalTable(rows: [
                    ('Date of Birth', student.dob),
                    ('Blood Group', student.bloodGroup),
                    ('Emergency Contact', student.contactNumber),
                    ("Father's Name", student.fatherName),
                    ("Mother's Name", student.motherName),
                  ], ink: ink),
                  const SizedBox(height: 22),
                  _FormalSectionHeader(label: 'ATTENDANCE', ink: ink),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _AttendanceTermBox(label: termI.label, present: termI.present, total: termI.total, ink: ink)),
                      const SizedBox(width: 10),
                      Expanded(child: _AttendanceTermBox(label: termII.label, present: termII.present, total: termII.total, ink: ink)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _FormalSectionHeader(label: 'ACADEMIC PERFORMANCE', ink: ink),
                  const SizedBox(height: 4),
                  Align(alignment: Alignment.centerLeft, child: Text(kExamResultName, style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.6), fontStyle: FontStyle.italic))),
                  const SizedBox(height: 10),
                  _MarksTable(marks: marks, total: total, maxTotal: maxTotal, pct: pct, ink: ink),
                  const SizedBox(height: 22),
                  _FormalSectionHeader(label: "TEACHER'S REMARKS", ink: ink),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('"${_performanceRemark(pct)}"', style: TextStyle(fontSize: 13, height: 1.5, color: ink, fontStyle: FontStyle.italic)),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(kClassTeacher, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: ink)),
                          Container(margin: const EdgeInsets.only(top: 4), width: 130, height: 1, color: ink.withValues(alpha: 0.5)),
                          const SizedBox(height: 4),
                          Text('Class Teacher', style: TextStyle(fontSize: 10, color: ink.withValues(alpha: 0.55))),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Issued on ${formatDMY(kToday)}', style: TextStyle(fontSize: 10, color: ink.withValues(alpha: 0.4))),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _FormalSectionHeader extends StatelessWidget {
  final String label;
  final Color ink;
  const _FormalSectionHeader({required this.label, required this.ink});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: ink.withValues(alpha: 0.35))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(label, style: TextStyle(color: ink, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1)),
        ),
        Expanded(child: Container(height: 1, color: ink.withValues(alpha: 0.35))),
      ],
    );
  }
}

class _FormalTable extends StatelessWidget {
  final List<(String, String)> rows;
  final Color ink;
  const _FormalTable({required this.rows, required this.ink});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: ink.withValues(alpha: 0.15)))),
            child: Row(
              children: [
                Expanded(child: Text(rows[i].$1, style: TextStyle(fontSize: 12, color: ink.withValues(alpha: 0.6)))),
                Text(rows[i].$2, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ink)),
              ],
            ),
          ),
      ],
    );
  }
}

class _AttendanceTermBox extends StatelessWidget {
  final String label;
  final int present;
  final int total;
  final Color ink;
  const _AttendanceTermBox({required this.label, required this.present, required this.total, required this.ink});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: ink.withValues(alpha: 0.6))),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: Border.all(color: ink.withValues(alpha: 0.3))),
          alignment: Alignment.center,
          child: Column(
            children: [
              Text('$present / $total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: ink)),
              const SizedBox(height: 2),
              Text('Days Present', style: TextStyle(fontSize: 10, color: ink.withValues(alpha: 0.55))),
            ],
          ),
        ),
      ],
    );
  }
}

class _MarksTable extends StatelessWidget {
  final List<SubjectMark> marks;
  final int total;
  final int maxTotal;
  final int pct;
  final Color ink;
  const _MarksTable({required this.marks, required this.total, required this.maxTotal, required this.pct, required this.ink});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: ink.withValues(alpha: 0.3))),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: ink.withValues(alpha: 0.3))), color: ink.withValues(alpha: 0.05)),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('SUBJECT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: ink.withValues(alpha: 0.6), letterSpacing: 0.5))),
                Expanded(flex: 2, child: Text('MARKS', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: ink.withValues(alpha: 0.6), letterSpacing: 0.5))),
                Expanded(flex: 2, child: Text('%', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: ink.withValues(alpha: 0.6), letterSpacing: 0.5))),
              ],
            ),
          ),
          for (var i = 0; i < marks.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: ink.withValues(alpha: 0.12)))),
              child: Row(
                children: [
                  Expanded(flex: 3, child: Text(marks[i].subject, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ink))),
                  Expanded(flex: 2, child: Text('${marks[i].marks}/${marks[i].maxMarks}', textAlign: TextAlign.right, style: TextStyle(fontSize: 13, color: ink))),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${marks[i].maxMarks == 0 ? 0 : ((marks[i].marks / marks[i].maxMarks) * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ink),
                    ),
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: ink.withValues(alpha: 0.5), width: 1.2))),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('TOTAL', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: ink))),
                Expanded(flex: 2, child: Text('$total/$maxTotal', textAlign: TextAlign.right, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: ink))),
                Expanded(flex: 2, child: Text('$pct%', textAlign: TextAlign.right, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: ink))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
