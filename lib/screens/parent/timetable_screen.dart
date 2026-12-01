import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const _dayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

const _subjectStyle = {
  'Mathematics': (icon: Icons.calculate_outlined, color: Color(0xFF3F51B5)),
  'Science': (icon: Icons.science_outlined, color: Color(0xFF00897B)),
  'English': (icon: Icons.menu_book_outlined, color: Color(0xFFEF6C00)),
  'Bengali': (icon: Icons.translate_outlined, color: Color(0xFFAD1457)),
  'Physical Education': (icon: Icons.sports_soccer_outlined, color: Color(0xFF2E7D32)),
  'Art & Craft': (icon: Icons.palette_outlined, color: Color(0xFF6A1B9A)),
};

({IconData icon, Color color}) _subjectStyleFor(String subject) {
  return _subjectStyle[subject] ?? (icon: Icons.auto_stories_outlined, color: const Color(0xFF455A64));
}

class TimetableScreen extends StatelessWidget {
  const TimetableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final todayIndex = DateTime.now().weekday <= 6 ? DateTime.now().weekday - 1 : 0;
    return DefaultTabController(
      length: _days.length,
      initialIndex: todayIndex,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7F5),
        appBar: AppBar(
          title: Text('$kClassName - $kSection Timetable'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final d in _dayShort) Tab(text: d)],
          ),
        ),
        body: TabBarView(
          children: [
            for (final day in _days) _DayPeriods(periods: kWeeklyTimetable[day] ?? const []),
          ],
        ),
      ),
    );
  }
}

class _DayPeriods extends StatelessWidget {
  final List<TimetablePeriod> periods;
  const _DayPeriods({required this.periods});

  @override
  Widget build(BuildContext context) {
    if (periods.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.weekend_outlined, size: 44, color: Colors.black26),
            SizedBox(height: 10),
            Text('No school today.', style: TextStyle(color: Colors.black54)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: periods.length,
      itemBuilder: (context, i) {
        final p = periods[i];
        final gap = i > 0 && periods[i - 1].endTime != p.startTime;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (gap) _BreakRow(from: periods[i - 1].endTime, to: p.startTime),
            _PeriodCard(period: p),
            if (i != periods.length - 1) const SizedBox(height: 10),
          ],
        );
      },
    );
  }
}

class _BreakRow extends StatelessWidget {
  final String from;
  final String to;
  const _BreakRow({required this.from, required this.to});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 22),
          const Icon(Icons.free_breakfast_outlined, size: 14, color: Colors.black38),
          const SizedBox(width: 8),
          Text('Break · $from - $to', style: const TextStyle(fontSize: 11, color: Colors.black45, fontStyle: FontStyle.italic)),
          const SizedBox(width: 8),
          const Expanded(child: Divider(height: 1)),
        ],
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  final TimetablePeriod period;
  const _PeriodCard({required this.period});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = _subjectStyleFor(period.subject);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(width: 4, decoration: BoxDecoration(color: style.color, borderRadius: BorderRadius.circular(4))),
            const SizedBox(width: 10),
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
              child: Text('${period.period}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: style.color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(style.icon, size: 18, color: style.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(period.subject, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.person_outline, size: 12, color: Colors.black45),
                      const SizedBox(width: 4),
                      Text(period.teacher, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: const Color(0xFFF0F1EE), borderRadius: BorderRadius.circular(10)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(period.startTime, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  Text(period.endTime, style: const TextStyle(fontSize: 10, color: Colors.black54)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
