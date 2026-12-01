import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../pdf/school_docs.dart';
import '../doc_preview_screen.dart';
import 'report_card_screen.dart';

Map<String, List<ExamRoutineRow>> _groupByExam(List<ExamRoutineRow> rows) {
  final grouped = <String, List<ExamRoutineRow>>{};
  for (final r in rows) {
    grouped.putIfAbsent(r.examName, () => []).add(r);
  }
  return grouped;
}

class ExamsScreen extends StatelessWidget {
  const ExamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming = kExamRoutine.where((r) => parseDMY(r.date).isAfter(now)).toList()
      ..sort((a, b) => parseDMY(a.date).compareTo(parseDMY(b.date)));
    final held = kExamRoutine.where((r) => !parseDMY(r.date).isAfter(now)).toList()
      ..sort((a, b) => parseDMY(b.date).compareTo(parseDMY(a.date)));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Examination'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Upcoming'), Tab(text: 'Held')],
          ),
        ),
        body: TabBarView(
          children: [
            _ExamList(grouped: _groupByExam(upcoming), showResultsLink: false),
            _ExamList(grouped: _groupByExam(held), showResultsLink: true),
          ],
        ),
      ),
    );
  }
}

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _indigo = Color(0xFF4F46E5);

class _ExamList extends StatelessWidget {
  final Map<String, List<ExamRoutineRow>> grouped;
  final bool showResultsLink;
  const _ExamList({required this.grouped, required this.showResultsLink});

  @override
  Widget build(BuildContext context) {
    if (grouped.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.event_note_outlined, size: 44, color: Colors.black26),
            SizedBox(height: 10),
            Text('Nothing here yet.', style: TextStyle(color: Colors.black54)),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [for (final entry in grouped.entries) _ExamBlock(name: entry.key, rows: entry.value, held: showResultsLink)],
    );
  }
}

/// One exam: a banner (name, dates, countdown, buttons) and its papers in date order.
class _ExamBlock extends StatelessWidget {
  final String name;
  final List<ExamRoutineRow> rows;
  final bool held;
  const _ExamBlock({required this.name, required this.rows, required this.held});

  @override
  Widget build(BuildContext context) {
    final sorted = [...rows]..sort((a, b) => parseDMY(a.date).compareTo(parseDMY(b.date)));
    final first = parseDMY(sorted.first.date), last = parseDMY(sorted.last.date);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysTo = first.difference(today).inDays;
    final range = first.month == last.month && first.year == last.year ? '${first.day} - ${last.day} ${_mon[last.month - 1]} ${last.year}' : '${first.day} ${_mon[first.month - 1]} - ${last.day} ${_mon[last.month - 1]} ${last.year}';
    final countdown = held ? 'Held' : daysTo <= 0 ? 'Going on' : daysTo == 1 ? 'Starts tomorrow' : 'Starts in $daysTo days';
    final isParent = kMyStaffId.isEmpty; // only a parent has "my child"; a teacher gets no admit card
    final nextRow = held ? null : sorted.where((r) => !parseDMY(r.date).isBefore(today)).firstOrNull;

    Widget action(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withValues(alpha: 0.25))),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 17, color: Colors.white),
                const SizedBox(width: 6),
                Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
              ]),
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3730A3), Color(0xFF6D28D9)]),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: const Color(0xFF312E81).withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 8), spreadRadius: -8)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                    child: Text(countdown, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ]),
                const SizedBox(height: 4),
                Text('$range  ·  ${sorted.length} ${sorted.length == 1 ? 'paper' : 'papers'}', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
                if ((held && name == kExamResultName) || isParent) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    if (held && name == kExamResultName) action(Icons.leaderboard_outlined, 'View results', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReportCardScreen(student: kMyChild)))),
                    if (held && name == kExamResultName && isParent) const SizedBox(width: 10),
                    if (isParent)
                      action(Icons.badge_outlined, 'Admit card', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DocPreviewScreen(title: 'Admit Card', fileName: 'Admit-Card-${kMyChild.name.replaceAll(' ', '-')}.pdf', make: () => buildAdmitCard(kMyChild, name))))),
                  ]),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE4E7EF)), boxShadow: const [BoxShadow(color: Color(0x0D1B2133), blurRadius: 10, offset: Offset(0, 3))]),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < sorted.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 76, color: Color(0xFFE4E7EF)),
                  _PaperRow(row: sorted[i], next: identical(sorted[i], nextRow)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaperRow extends StatelessWidget {
  final ExamRoutineRow row;
  final bool next;
  const _PaperRow({required this.row, required this.next});

  @override
  Widget build(BuildContext context) {
    final d = parseDMY(row.date);
    final inv = row.invigilator.trim();
    return Container(
      color: next ? _indigo.withValues(alpha: 0.05) : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(color: _indigo.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text('${d.day}', style: const TextStyle(color: _indigo, fontWeight: FontWeight.w800, fontSize: 18, height: 1.1)),
              Text(_mon[d.month - 1].toUpperCase(), style: const TextStyle(color: _indigo, fontWeight: FontWeight.w700, fontSize: 10.5)),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(child: Text(row.subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                  if (next) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: _indigo, borderRadius: BorderRadius.circular(10)),
                      child: const Text('NEXT', style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                    ),
                  ],
                ]),
                const SizedBox(height: 3),
                Text('${_wd[d.weekday - 1]}  ·  ${row.time}${inv.isEmpty || inv == '-' ? '' : '  ·  $inv'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7285))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
