import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../pdf/pdf_docs.dart';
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
      padding: const EdgeInsets.all(16),
      children: [
        for (final entry in grouped.entries) ...[
          Row(
            children: [
              Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
              if (showResultsLink && entry.key == kExamResultName)
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReportCardScreen(student: kMyChild))),
                  icon: const Icon(Icons.leaderboard_outlined, size: 16),
                  label: const Text('View Results'),
                ),
              // Only a parent has "my child"; a teacher opening this screen gets no admit card.
              if (kMyStaffId.isEmpty)
                IconButton(
                  tooltip: 'Download admit card',
                  icon: const Icon(Icons.badge_outlined, size: 20),
                  onPressed: () => shareAdmitCard(kMyChild, entry.key).catchError((e) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not make the admit card: $e')));
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final row in entry.value) ...[
            _ExamRowCard(row: row),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _ExamRowCard extends StatelessWidget {
  final ExamRoutineRow row;
  const _ExamRowCard({required this.row});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(Icons.description_outlined, size: 18, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.subject, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 12, color: Colors.black45),
                    const SizedBox(width: 4),
                    Text(row.time, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.shield_outlined, size: 12, color: Colors.black45),
                    const SizedBox(width: 4),
                    Text('Invigilator: ${row.invigilator}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFF0F1EE), borderRadius: BorderRadius.circular(10)),
            child: Text(row.date, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
