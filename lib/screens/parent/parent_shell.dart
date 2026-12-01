import '../../widgets/app_bottom_bar.dart';
import '../../widgets/home_parts.dart';
import '../change_password_dialog.dart';
import '../../data/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/live_attendance.dart';
import 'exams_screen.dart';
import 'fees_screen.dart';
import 'report_card_screen.dart';
import 'timetable_screen.dart';

class ParentShell extends ConsumerStatefulWidget {
  const ParentShell({super.key});

  @override
  ConsumerState<ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends ConsumerState<ParentShell> {
  int _index = 0;

  static const _titles = ['Home', 'Attendance', 'Homework', 'Notices', 'Profile'];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: IndexedStack(
        index: _index,
        children: [
          _ParentHomeTab(userName: user?.name ?? 'Parent', onOpenTab: (i) => setState(() => _index = i)),
          const _ParentAttendanceTab(),
          const _ParentHomeworkTab(),
          const _ParentNoticesTab(),
          _ParentProfileTab(userName: user?.name ?? 'Parent'),
        ],
      ),
      bottomNavigationBar: AppBottomBar(index: _index, onChanged: (i) => setState(() => _index = i)),
    );
  }
}

class _ParentHomeTab extends ConsumerWidget {
  final String userName;
  final void Function(int tab) onOpenTab; // 1 = Attendance, 2 = Homework, 3 = Notices
  const _ParentHomeTab({required this.userName, required this.onOpenTab});

  void _open(BuildContext context, Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  Widget _shortcut(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: flatCard(),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: const Color(0xFF4F46E5).withValues(alpha: 0.09), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: const Color(0xFF4F46E5), size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
            const Icon(Icons.chevron_right, size: 18, color: Colors.black26),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(attendanceProvider);
    final homework = ref.watch(homeworkProvider).where((h) => h.published).toList();
    final notices = ref.watch(noticeProvider);
    final child = kMyChild;

    final presentCount = attendance.where((d) => d.presentRollNos.contains(child.rollNo)).length;
    final attendancePct = attendance.isEmpty ? null : ((presentCount / attendance.length) * 100).round();
    final marks = kExamResults[child.id] ?? const <SubjectMark>[];
    final obtained = marks.fold<int>(0, (s, m) => s + m.marks);
    final full = marks.fold<int>(0, (s, m) => s + m.maxMarks);
    final resultPct = full == 0 ? null : ((obtained / full) * 100).round();
    final nextExam = (kExamRoutine.where((r) => parseDMY(r.date).isAfter(DateTime.now())).toList()..sort((a, b) => parseDMY(a.date).compareTo(parseDMY(b.date)))).firstOrNull;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    String when(DateTime d) {
      final days = d.difference(today).inDays;
      return days == 0 ? 'Today' : days == 1 ? 'Tomorrow' : days < 0 ? 'Overdue' : '${d.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]}';
    }

    final hwDue = homework.where((h) => !parseDMY(h.dueOn).isBefore(today)).toList()..sort((a, b) => parseDMY(a.dueOn).compareTo(parseDMY(b.dueOn)));
    final unpaid = kFeeRecords.where((r) => r.due > 0).toList();
    const red = Color(0xFFC62828);
    Widget row(String title, String right, {VoidCallback? onTap, Color? rightColor, String? sub}) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                      if (sub != null && sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: inkMuted, fontSize: 12.5)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(right, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: rightColor ?? inkMuted)),
              ],
            ),
          ),
        );
    Widget group(List<Widget> rows) => Container(
          decoration: flatCard(),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [for (var i = 0; i < rows.length; i++) ...[if (i > 0) const Divider(height: 1, color: hairline), rows[i]]]),
        );
    Widget title(String t, {String? trailing, VoidCallback? onTap}) => Padding(padding: const EdgeInsets.fromLTRB(2, 22, 2, 8), child: sectionHeader(t, trailing: trailing, onTap: onTap));

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        homeBanner(
          context,
          initials: child.name.trim().split(RegExp(r'\s+')).map((p) => p[0]).take(2).join().toUpperCase(),
          hello: 'Parent',
          name: child.name,
          chips: ['${child.className} - ${child.section}', 'Roll ${child.rollNo}', child.admissionNo],
          stats: [
            bannerStat(Icons.event_available_outlined, 'Attendance', attendancePct == null ? '-' : '$attendancePct%', tone: 1, onTap: () => onOpenTab(1)),
            bannerStat(Icons.account_balance_wallet_outlined, 'Fees due', '₹ ${unpaid.fold<int>(0, (a, r) => a + r.due)}', tone: 2, onTap: () => _open(context, const FeesScreen())),
            bannerStat(Icons.workspace_premium_outlined, 'Latest result', resultPct == null ? '-' : '$resultPct%', tone: 0, onTap: () => _open(context, ReportCardScreen(student: child))),
            bannerStat(Icons.edit_note_rounded, 'Homework due', '${hwDue.length}', tone: 3, onTap: () => onOpenTab(2)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
        const LiveTodayCard(),

        () {
          // What needs attention, soonest first: unpaid fees, the next exam, homework. Each has a type icon and a due chip.
          final items = <({DateTime date, Widget tile})>[];
          Widget tile(IconData icon, Color color, String title, String sub, String chip, Color chipColor, VoidCallback onTap, {bool bold = false}) => InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
                        child: Icon(icon, color: color, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            const SizedBox(height: 1),
                            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: inkMuted, fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(color: chipColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                        child: Text(chip, style: TextStyle(color: chipColor, fontSize: 12, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              );
          Color urgency(DateTime d) {
            final days = d.difference(today).inDays;
            return days <= 1 ? const Color(0xFFD97706) : const Color(0xFF6B7285);
          }
          for (final r in unpaid) {
            final d = parseDMY(r.dueDate);
            items.add((date: d, tile: tile(Icons.currency_rupee_rounded, const Color(0xFFE0356A), 'Pay fees', '${r.title} · due ${when(d)}', '₹ ${r.due}', red, () => _open(context, const FeesScreen()))));
          }
          if (nextExam != null) {
            final d = parseDMY(nextExam.date);
            items.add((date: d, tile: tile(Icons.event_note_rounded, const Color(0xFFF08A1C), '${nextExam.subject} exam', '${nextExam.examName} · ${nextExam.time}', when(d), urgency(d), () => _open(context, const ExamsScreen()))));
          }
          for (final h in hwDue) {
            final d = parseDMY(h.dueOn);
            items.add((date: d, tile: tile(Icons.edit_note_rounded, const Color(0xFF2F64E6), h.title, '${h.subject} homework', when(d), urgency(d), () => onOpenTab(2))));
          }
          if (items.isEmpty) return const SizedBox.shrink();
          items.sort((a, b) => a.date.compareTo(b.date));
          const max = 3;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            title('Needs attention', trailing: hwDue.isNotEmpty ? 'All homework' : null, onTap: () => onOpenTab(2)),
            group([for (final i in items.take(max)) i.tile]),
          ]);
        }(),

        if (notices.isNotEmpty) ...[
          title('Latest notice', trailing: 'All', onTap: () => onOpenTab(3)),
          group([row(notices.first.title, notices.first.date, sub: notices.first.message, onTap: () => onOpenTab(3))]),
        ],

        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: _shortcut(Icons.schedule_outlined, 'Timetable', () => _open(context, const TimetableScreen()))),
            const SizedBox(width: 12),
            Expanded(child: _shortcut(Icons.description_outlined, 'Exam routine', () => _open(context, const ExamsScreen()))),
          ],
        ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StudentProfileCard extends StatelessWidget {
  final Student student;
  const _StudentProfileCard({required this.student});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = student.name.trim().split(RegExp(r'\s+')).map((p) => p[0]).take(2).join().toUpperCase();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 26, backgroundColor: scheme.primary, child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('${student.className} - ${student.section} · Roll ${student.rollNo}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _factChip(scheme, 'Admission No.', student.admissionNo),
              _factChip(scheme, 'Date of Birth', student.dob),
              _factChip(scheme, 'Blood Group', student.bloodGroup),
            ],
          ),
          const SizedBox(height: 16),
          _detailRow(scheme, Icons.man_outlined, "Father's Name", student.fatherName),
          _detailRow(scheme, Icons.woman_outlined, "Mother's Name", student.motherName),
          _detailRow(scheme, Icons.call_outlined, 'Contact', student.contactNumber),
          _detailRow(scheme, Icons.location_on_outlined, 'Address', student.address, isLast: true),
        ],
      ),
    );
  }

  Widget _factChip(ColorScheme scheme, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.black54)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: scheme.primary)),
        ],
      ),
    );
  }

  Widget _detailRow(ColorScheme scheme, IconData icon, String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
            child: Icon(icon, size: 14, color: scheme.primary),
          ),
          const SizedBox(width: 10),
          SizedBox(width: 92, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

const _monthNamesFull = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December',
];
const _monthAbbrev = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
const _weekdayLabelsMonFirst = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

class _MonthStat {
  final int year;
  final int month;
  final int present;
  final int absent;
  final int leave;
  const _MonthStat({required this.year, required this.month, required this.present, required this.absent, required this.leave});
}

List<_MonthStat> _buildMonthStats(List<AttendanceDay> attendance) {
  final byMonth = <String, List<AttendanceDay>>{};
  for (final d in attendance) {
    final date = parseDMY(d.date);
    byMonth.putIfAbsent('${date.year}-${date.month}', () => []).add(d);
  }
  final stats = <_MonthStat>[];
  for (final key in byMonth.keys) {
    final parts = key.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    var present = 0, absent = 0, leave = 0;
    for (final d in byMonth[key]!) {
      if (d.leaveRollNos.contains(kMyChild.rollNo)) {
        leave++;
      } else if (d.presentRollNos.contains(kMyChild.rollNo)) {
        present++;
      } else {
        absent++;
      }
    }
    stats.add(_MonthStat(year: year, month: month, present: present, absent: absent, leave: leave));
  }
  stats.sort((a, b) => a.year != b.year ? a.year.compareTo(b.year) : a.month.compareTo(b.month));
  return stats;
}

class _ParentAttendanceTab extends ConsumerWidget {
  const _ParentAttendanceTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(attendanceProvider);
    if (attendance.isEmpty) {
      return ListView(padding: const EdgeInsets.all(16), children: const [LiveTodayCard(), SizedBox(height: 24), Center(child: Text('No past attendance recorded yet.'))]);
    }
    final months = _buildMonthStats(attendance);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const LiveTodayCard(),
        const SizedBox(height: 14),
        for (var i = 0; i < months.length; i++) ...[
          if (i == 0 || months[i].year != months[i - 1].year) ...[
            if (i != 0) const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('Year ${months[i].year}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.primary)),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _MonthRow(
              stat: months[i],
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AttendanceMonthDetail(year: months[i].year, month: months[i].month))),
            ),
          ),
        ],
      ],
    );
  }
}

class _MonthRow extends StatelessWidget {
  final _MonthStat stat;
  final VoidCallback onTap;
  const _MonthRow({required this.stat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: const Color(0xFFF6F7F5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE4E7EF))),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: scheme.primary,
                child: Text(_monthAbbrev[stat.month - 1], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
              ),
              const SizedBox(width: 10),
              Expanded(child: _StatPill(value: stat.present, label: 'Present', bg: const Color(0xFFDCF7E3), fg: const Color(0xFF2E7D32))),
              const SizedBox(width: 6),
              Expanded(child: _StatPill(value: stat.absent, label: 'Absent', bg: const Color(0xFFFCE4E4), fg: const Color(0xFFC62828))),
              const SizedBox(width: 6),
              Expanded(child: _StatPill(value: stat.leave, label: 'Leave', bg: const Color(0xFFDCEBFC), fg: const Color(0xFF1565C0))),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: Colors.black38),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final int value;
  final String label;
  final Color bg;
  final Color fg;
  const _StatPill({required this.value, required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Column(
        children: [
          Text('$value', style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 14)),
          Text(label, style: TextStyle(color: fg, fontSize: 10)),
        ],
      ),
    );
  }
}

class AttendanceMonthDetail extends ConsumerWidget {
  final int year;
  final int month;
  const AttendanceMonthDetail({super.key, required this.year, required this.month});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(attendanceProvider);
    final byDate = {
      for (final d in attendance) parseDMY(d.date): d,
    };
    final firstOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingBlanks = (firstOfMonth.weekday - DateTime.monday) % 7;

    var present = 0, absent = 0, leave = 0;
    for (var day = 1; day <= daysInMonth; day++) {
      final rec = byDate[DateTime(year, month, day)];
      if (rec == null) continue;
      if (rec.leaveRollNos.contains(kMyChild.rollNo)) {
        leave++;
      } else if (rec.presentRollNos.contains(kMyChild.rollNo)) {
        present++;
      } else {
        absent++;
      }
    }

    final firstRecorded = attendance.isEmpty ? DateTime(year, month) : parseDMY(attendance.first.date);
    final lastRecorded = attendance.isEmpty ? DateTime(year, month) : parseDMY(attendance.last.date);
    final canGoBack = DateTime(year, month).isAfter(DateTime(firstRecorded.year, firstRecorded.month));
    final canGoForward = DateTime(year, month).isBefore(DateTime(lastRecorded.year, lastRecorded.month));

    void goTo(int deltaMonths) {
      final target = DateTime(year, month + deltaMonths);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => AttendanceMonthDetail(year: target.year, month: target.month)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F5),
      appBar: AppBar(
        title: Text('${_monthNamesFull[month - 1]} $year'),
        actions: [
          IconButton(icon: const Icon(Icons.chevron_left), onPressed: canGoBack ? () => goTo(-1) : null),
          IconButton(icon: const Icon(Icons.chevron_right), onPressed: canGoForward ? () => goTo(1) : null),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE4E7EF))),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (final l in _weekdayLabelsMonFirst)
                        Expanded(child: Center(child: Text(l, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black45)))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: leadingBlanks + daysInMonth,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
                    itemBuilder: (context, i) {
                      if (i < leadingBlanks) return const SizedBox.shrink();
                      final day = i - leadingBlanks + 1;
                      final date = DateTime(year, month, day);
                      final rec = byDate[date];
                      final isToday = date.year == kToday.year && date.month == kToday.month && date.day == kToday.day;
                      return _MonthDayCell(day: day, record: rec, isToday: isToday);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _StatPill(value: present, label: 'Present', bg: const Color(0xFFDCF7E3), fg: const Color(0xFF2E7D32))),
              const SizedBox(width: 8),
              Expanded(child: _StatPill(value: absent, label: 'Absent', bg: const Color(0xFFFCE4E4), fg: const Color(0xFFC62828))),
              const SizedBox(width: 8),
              Expanded(child: _StatPill(value: leave, label: 'Leave', bg: const Color(0xFFDCEBFC), fg: const Color(0xFF1565C0))),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthDayCell extends StatelessWidget {
  final int day;
  final AttendanceDay? record;
  final bool isToday;
  const _MonthDayCell({required this.day, required this.record, this.isToday = false});

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.transparent;
    Color fg = Colors.black45;
    if (record != null) {
      if (record!.leaveRollNos.contains(kMyChild.rollNo)) {
        bg = const Color(0xFFDCEBFC);
        fg = const Color(0xFF1565C0);
      } else if (record!.presentRollNos.contains(kMyChild.rollNo)) {
        bg = const Color(0xFFDCF7E3);
        fg = const Color(0xFF2E7D32);
      } else {
        bg = const Color(0xFFFCE4E4);
        fg = const Color(0xFFC62828);
      }
    }
    return Padding(
      padding: const EdgeInsets.all(3),
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: isToday ? Border.all(color: Theme.of(context).colorScheme.primary, width: 2) : null,
          ),
          alignment: Alignment.center,
          child: Text('$day', style: TextStyle(fontSize: 12, color: fg, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

class _ParentHomeworkTab extends ConsumerStatefulWidget {
  const _ParentHomeworkTab();

  @override
  ConsumerState<_ParentHomeworkTab> createState() => _ParentHomeworkTabState();
}

class _ParentHomeworkTabState extends ConsumerState<_ParentHomeworkTab> {
  String _subjectFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final allHomework = ref.watch(homeworkProvider).where((h) => h.published).toList();
    final subjects = ['All', ...{for (final h in allHomework) h.subject}];
    final homework = _subjectFilter == 'All' ? allHomework : allHomework.where((h) => h.subject == _subjectFilter).toList();

    if (allHomework.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 48, color: Colors.black26),
            const SizedBox(height: 12),
            const Text('No homework published yet.', style: TextStyle(color: Colors.black54)),
          ],
        ),
      );
    }

    return Column(
      children: [
        () {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final todo = allHomework.where((h) => !parseDMY(h.dueOn).isBefore(today)).length;
          final soon = allHomework.where((h) {
            final d = parseDMY(h.dueOn).difference(today).inDays;
            return d >= 0 && d <= 1;
          }).length;
          final past = allHomework.length - todo;
          Widget tile(String label, int n, Color a, Color b) => Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, b]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: b.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 7), spreadRadius: -6)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24, height: 1)),
                      const SizedBox(height: 4),
                      Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              );
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(children: [
              tile('To do', todo, const Color(0xFF8A6BFF), const Color(0xFF5A3FE0)),
              const SizedBox(width: 10),
              tile('Due soon', soon, const Color(0xFFFFC247), const Color(0xFFF08A1C)),
              const SizedBox(width: 10),
              tile('Past', past, const Color(0xFF94A3B8), const Color(0xFF64748B)),
            ]),
          );
        }(),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: subjects.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final s = subjects[i];
              final selected = s == _subjectFilter;
              return ChoiceChip(
                label: Text(s),
                selected: selected,
                onSelected: (_) => setState(() => _subjectFilter = s),
                selectedColor: scheme.primary,
                labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87, fontWeight: FontWeight.w600, fontSize: 12),
                backgroundColor: Colors.white,
                side: BorderSide(color: selected ? scheme.primary : Colors.black12),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _HomeworkGroupedList(homework: homework),
        ),
      ],
    );
  }
}

const _subjectColors = [Color(0xFF4F46E5), Color(0xFF0EA5E9), Color(0xFF10B981), Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFFEF4444)];
Color _subjectColor(String subject) => _subjectColors[subject.codeUnits.fold<int>(0, (a, b) => a + b) % _subjectColors.length];

/// Due today / tomorrow / in N days / past, with a colour that says how urgent it is.
({String text, Color color}) _dueInfo(HomeworkItem h) {
  final now = DateTime.now();
  final days = parseDMY(h.dueOn).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days < 0) return (text: 'Past due', color: Colors.black45);
  if (days == 0) return (text: 'Due today', color: const Color(0xFFDC2626));
  if (days == 1) return (text: 'Due tomorrow', color: const Color(0xFFD97706));
  return (text: 'Due in $days days', color: const Color(0xFF059669));
}

/// "Due tomorrow" -> "Tomorrow", "Due in 3 days" -> "In 3 days", "Past due" stays.
String _chipText(String t) {
  final r = t.replaceFirst('Due in ', 'In ').replaceFirst('Due ', '');
  return r.isEmpty ? r : r[0].toUpperCase() + r.substring(1);
}

class _HomeworkGroupedList extends StatelessWidget {
  final List<HomeworkItem> homework;
  const _HomeworkGroupedList({required this.homework});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todo = homework.where((h) => !parseDMY(h.dueOn).isBefore(today)).toList()..sort((a, b) => parseDMY(a.dueOn).compareTo(parseDMY(b.dueOn)));
    final past = homework.where((h) => parseDMY(h.dueOn).isBefore(today)).toList()..sort((a, b) => parseDMY(b.dueOn).compareTo(parseDMY(a.dueOn)));
    Widget header(String text, int n) => Padding(
          padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
          child: Text('$text · $n', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black54)),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        if (todo.isNotEmpty) ...[header('To do', todo.length), for (final h in todo) _HomeworkRow(homework: h)],
        if (past.isNotEmpty) ...[header('Past', past.length), for (final h in past) _HomeworkRow(homework: h)],
      ],
    );
  }
}

class _HomeworkRow extends StatelessWidget {
  final HomeworkItem homework;
  const _HomeworkRow({required this.homework});

  void _openDetails(BuildContext context) {
    final color = _subjectColor(homework.subject);
    final due = _dueInfo(homework);
    Widget chip(String t, Color c) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
          child: Text(t, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
        );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Wrap(spacing: 8, runSpacing: 6, children: [chip(homework.subject, color), chip(due.text, due.color)]),
            const SizedBox(height: 12),
            Text(homework.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, height: 1.25)),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.person_outline, size: 16, color: Colors.black45),
              const SizedBox(width: 6),
              Text(homework.teacher, style: const TextStyle(fontSize: 13, color: Colors.black54)),
              const SizedBox(width: 16),
              const Icon(Icons.event_outlined, size: 16, color: Colors.black45),
              const SizedBox(width: 6),
              Text('Given ${homework.assignedOn} · Due ${homework.dueOn}', style: const TextStyle(fontSize: 13, color: Colors.black54)),
            ]),
            const SizedBox(height: 20),
            Text(homework.questions.isEmpty ? 'Details' : 'What to do', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 10),
            if (homework.questions.isEmpty)
              const Text('Your teacher has not added any details. Ask in class.', style: TextStyle(color: Colors.black54, fontSize: 14)),
            for (var q = 0; q < homework.questions.length; q++)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF6F7F5), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(radius: 12, backgroundColor: color.withValues(alpha: 0.15), child: Text('${q + 1}', style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 12))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(homework.questions[q], style: const TextStyle(fontSize: 14, height: 1.45))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _subjectColor(homework.subject);
    final due = _dueInfo(homework);
    final past = due.text == 'Past due';
    final tone = past ? Colors.black38 : color;
    final n = homework.questions.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E7EF)),
        boxShadow: const [BoxShadow(color: Color(0x0D1B2133), blurRadius: 10, offset: Offset(0, 3))],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetails(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: tone.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                child: Text(homework.subject.characters.first.toUpperCase(), style: TextStyle(color: tone, fontWeight: FontWeight.w800, fontSize: 19)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(homework.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, height: 1.25, color: past ? Colors.black54 : Colors.black87)),
                    const SizedBox(height: 3),
                    Text('${homework.subject} · ${n == 0 ? 'No details' : '$n ${n == 1 ? 'task' : 'tasks'}'}', style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7285))),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: due.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Text(_chipText(due.text), style: TextStyle(color: due.color, fontSize: 11.5, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParentNoticesTab extends ConsumerStatefulWidget {
  const _ParentNoticesTab();

  @override
  ConsumerState<_ParentNoticesTab> createState() => _ParentNoticesTabState();
}

class _ParentNoticesTabState extends ConsumerState<_ParentNoticesTab> {
  bool _importantOnly = false;

  void _open(Notice n) {
    final high = n.priority == 'HIGH';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                if (high) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(20)),
                    child: const Text('Important', style: TextStyle(color: Color(0xFFDC2626), fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(n.date, style: const TextStyle(color: Colors.black54, fontSize: 13)),
              ]),
              const SizedBox(height: 12),
              Text(n.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.25)),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(n.message.isEmpty ? 'No more details.' : n.message, style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.black87)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Today", "Yesterday", "3 days ago", else the date.
  String _ago(DateTime d, DateTime today) {
    final days = today.difference(d).inDays;
    return days <= 0 ? 'Today' : days == 1 ? 'Yesterday' : days < 7 ? '$days days ago' : formatDMY(d);
  }

  @override
  Widget build(BuildContext context) {
    final all = [...ref.watch(noticeProvider)]..sort((a, b) => parseDMY(b.date).compareTo(parseDMY(a.date)));
    if (all.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.campaign_outlined, size: 48, color: Colors.black26),
          SizedBox(height: 12),
          Text('No notices yet.', style: TextStyle(color: Colors.black54)),
        ]),
      );
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final important = all.where((n) => n.priority == 'HIGH').length;
    final shown = _importantOnly ? all.where((n) => n.priority == 'HIGH').toList() : all;
    final recent = shown.where((n) => today.difference(parseDMY(n.date)).inDays < 7).toList();
    final older = shown.where((n) => today.difference(parseDMY(n.date)).inDays >= 7).toList();
    const indigo = Color(0xFF4F46E5);
    const red = Color(0xFFDC2626);

    Widget chip(String label, bool on, VoidCallback tap) => ChoiceChip(
          label: Text(label),
          selected: on,
          onSelected: (_) => tap(),
          showCheckmark: false,
          selectedColor: indigo,
          backgroundColor: Colors.white,
          side: BorderSide(color: on ? indigo : const Color(0xFFE4E7EF)),
          labelStyle: TextStyle(color: on ? Colors.white : Colors.black87, fontWeight: FontWeight.w700, fontSize: 12.5),
        );

    Widget card(Notice n) {
      final high = n.priority == 'HIGH';
      final accent = high ? red : indigo;
      final d = parseDMY(n.date);
      final fresh = today.difference(d).inDays <= 2;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: high ? red.withValues(alpha: 0.25) : const Color(0xFFE4E7EF)),
          boxShadow: const [BoxShadow(color: Color(0x0D1B2133), blurRadius: 10, offset: Offset(0, 3))],
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _open(n),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: accent.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(13)),
                  child: Icon(high ? Icons.error_outline_rounded : Icons.notifications_none_rounded, color: accent, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.25)),
                      if (n.message.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(n.message, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF6B7285))),
                      ],
                      const SizedBox(height: 8),
                      Row(children: [
                        const Icon(Icons.schedule_rounded, size: 13, color: Color(0xFF8A90A2)),
                        const SizedBox(width: 4),
                        Text(_ago(d, today), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8A90A2))),
                        if (high) ...[
                          const SizedBox(width: 8),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: const Text('Important', style: TextStyle(color: red, fontSize: 10.5, fontWeight: FontWeight.w800))),
                        ],
                        if (fresh) ...[
                          const SizedBox(width: 6),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: indigo, borderRadius: BorderRadius.circular(10)), child: const Text('NEW', style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.5))),
                        ],
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget header(String t) => Padding(padding: const EdgeInsets.fromLTRB(2, 6, 2, 8), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF6B7285))));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      children: [
        if (important > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(children: [
              chip('All · ${all.length}', !_importantOnly, () => setState(() => _importantOnly = false)),
              const SizedBox(width: 8),
              chip('Important · $important', _importantOnly, () => setState(() => _importantOnly = true)),
            ]),
          ),
        if (recent.isNotEmpty) ...[header('This week'), for (final n in recent) card(n)],
        if (older.isNotEmpty) ...[header('Earlier'), for (final n in older) card(n)],
      ],
    );
  }
}

class _ParentProfileTab extends ConsumerStatefulWidget {
  final String userName;
  const _ParentProfileTab({required this.userName});

  @override
  ConsumerState<_ParentProfileTab> createState() => _ParentProfileTabState();
}

class _ParentProfileTabState extends ConsumerState<_ParentProfileTab> {
  void _showInfoDialog(String title, String message) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)))),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(message, style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.black87)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    if (!await confirmLogout(context) || !mounted) return;
    clearSession();
    ref.read(currentUserProvider.notifier).state = null;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = widget.userName.trim().split(RegExp(r'\s+')).map((p) => p[0]).take(2).join().toUpperCase();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Column(
            children: [
              CircleAvatar(radius: 36, backgroundColor: scheme.primary, child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22))),
              const SizedBox(height: 12),
              Text(widget.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const Text('Parent', style: TextStyle(color: Colors.black54, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text('Student Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 10),
        _StudentProfileCard(student: kMyChild),
        const SizedBox(height: 24),
        const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE4E7EF))),
          child: Column(
            children: [
              _ProfileOptionTile(
                icon: Icons.assignment_outlined,
                title: 'Report Card',
                subtitle: 'Attendance, marks & teacher remarks',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReportCardScreen(student: kMyChild))),
              ),
              const Divider(height: 1, indent: 56),
              _ProfileOptionTile(
                icon: Icons.lock_outline,
                title: 'Change password',
                subtitle: 'Choose a new password',
                onTap: () async {
                  final done = await chooseOwnPassword(context);
                  if (done != null && context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed')));
                },
              ),
              const Divider(height: 1, indent: 56),
              _ProfileOptionTile(
                icon: Icons.help_outline,
                title: 'Help & Support',
                subtitle: 'Contact the school office',
                onTap: () => _showInfoDialog('Help & Support', 'For any queries, contact the school office at +91 33 2500 1234 or visit during office hours, 9 AM - 3 PM, Monday to Saturday.'),
              ),
              const Divider(height: 1, indent: 56),
              _ProfileOptionTile(
                icon: Icons.info_outline,
                title: 'About',
                subtitle: 'App version & school info',
                onTap: () => _showInfoDialog('About', 'Saptagram Kishalaya Mission\nParent App · Version 1.0.0'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Material(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _confirmLogout,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('Log out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  const _ProfileOptionTile({required this.icon, required this.title, required this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: scheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.black38),
          ],
        ),
      ),
    );
  }
}

