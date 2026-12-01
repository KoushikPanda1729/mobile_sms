import '../../data/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/live_attendance.dart';
import '../../widgets/notice_card.dart';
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
          _ParentHomeTab(userName: user?.name ?? 'Parent'),
          const _ParentAttendanceTab(),
          const _ParentHomeworkTab(),
          const _ParentNoticesTab(),
          _ParentProfileTab(userName: user?.name ?? 'Parent'),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.event_available_outlined), selectedIcon: Icon(Icons.event_available), label: 'Attendance'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Homework'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'Notices'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

const _billColors = {
  'Paid': Color(0xFF2E7D32),
  'Due': Color(0xFFEF6C00),
  'Overdue': Color(0xFFC62828),
  'Partial': Color(0xFF1565C0),
};

class _ParentHomeTab extends ConsumerWidget {
  final String userName;
  const _ParentHomeTab({required this.userName});

  void _open(BuildContext context, Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(attendanceProvider);
    final homework = ref.watch(homeworkProvider).where((h) => h.published).toList();
    final notices = ref.watch(noticeProvider);
    final scheme = Theme.of(context).colorScheme;
    final child = kMyChild;

    final presentCount = attendance.where((d) => d.presentRollNos.contains(child.rollNo)).length;
    final attendancePct = attendance.isEmpty ? null : ((presentCount / attendance.length) * 100).round();
    final marks = kExamResults[child.id] ?? const <SubjectMark>[];
    final obtained = marks.fold<int>(0, (s, m) => s + m.marks);
    final full = marks.fold<int>(0, (s, m) => s + m.maxMarks);
    final resultPct = full == 0 ? null : ((obtained / full) * 100).round();
    final totalDue = kFeeRecords.fold<int>(0, (s, r) => s + r.due);
    final nextExam = (kExamRoutine.where((r) => parseDMY(r.date).isAfter(DateTime.now())).toList()..sort((a, b) => parseDMY(a.date).compareTo(parseDMY(b.date)))).firstOrNull;
    final initials = child.name.trim().split(RegExp(r'\s+')).map((p) => p[0]).take(2).join().toUpperCase();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Student banner with the three numbers a parent looks at first.
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [scheme.primary, const Color(0xFF7C3AED)]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: scheme.primary.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2)),
                    child: CircleAvatar(radius: 28, backgroundColor: Colors.white.withValues(alpha: 0.22), child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18))),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Welcome back', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                        Text(child.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 19, height: 1.15)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _bannerChip('${child.className} - ${child.section}'),
                            _bannerChip('Roll ${child.rollNo}'),
                            _bannerChip(child.admissionNo),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _bannerStat(Icons.event_available_outlined, 'Attendance', attendancePct == null ? '-' : '$attendancePct%')),
                  const SizedBox(width: 10),
                  Expanded(child: _bannerStat(Icons.account_balance_wallet_outlined, 'Fees due', '₹ $totalDue')),
                  const SizedBox(width: 10),
                  Expanded(child: _bannerStat(Icons.workspace_premium_outlined, 'Latest result', resultPct == null ? '-' : '$resultPct%')),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LiveTodayCard(),
              const SizedBox(height: 18),
              // Quick actions.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _action(context, Icons.schedule_outlined, 'Timetable', const Color(0xFF1E88E5), () => _open(context, const TimetableScreen())),
                  _action(context, Icons.description_outlined, 'Exams', const Color(0xFFEF6C00), () => _open(context, const ExamsScreen())),
                  _action(context, Icons.assignment_outlined, 'Report card', const Color(0xFF8E24AA), () => _open(context, ReportCardScreen(student: child))),
                  _action(context, Icons.receipt_long_outlined, 'Fees', const Color(0xFF2E7D32), () => _open(context, const FeesScreen())),
                ],
              ),
              const SizedBox(height: 22),

              // All bills (the whole section is left out when the student has none).
              if (kFeeRecords.isNotEmpty) ...[
                _sectionHeader('Fees & bills', trailing: totalDue > 0 ? 'Due ₹ $totalDue' : 'All paid', trailingColor: totalDue > 0 ? const Color(0xFFC62828) : const Color(0xFF2E7D32), onTap: () => _open(context, const FeesScreen())),
                const SizedBox(height: 8),
                for (final r in kFeeRecords) ...[
                  _BillTile(record: r, onTap: () => _open(context, const FeesScreen())),
                  const SizedBox(height: 8),
                ],
              ],

              // Result with a bar per subject.
              if (marks.isNotEmpty) ...[
                const SizedBox(height: 14),
                _sectionHeader(kExamResultName.isEmpty ? 'Latest result' : 'Result · $kExamResultName', trailing: 'Report card', onTap: () => _open(context, ReportCardScreen(student: child))),
                const SizedBox(height: 8),
                _ResultCard(marks: marks, pct: resultPct ?? 0, obtained: obtained, full: full),
              ],

              if (homework.isNotEmpty) ...[
                const SizedBox(height: 22),
                _sectionHeader('Homework due', trailing: '${homework.length}'),
                const SizedBox(height: 8),
                for (final h in homework.take(3)) ...[
                  _InfoTile(icon: Icons.menu_book_outlined, title: h.title, subtitle: h.subject, trailing: 'Due ${h.dueOn}'),
                  const SizedBox(height: 8),
                ],
              ],

              if (nextExam != null) ...[
                const SizedBox(height: 14),
                _sectionHeader('Upcoming exam'),
                const SizedBox(height: 8),
                _InfoTile(icon: Icons.event_note_outlined, title: '${nextExam.examName} · ${nextExam.subject}', subtitle: nextExam.time, trailing: nextExam.date),
              ],

              if (notices.isNotEmpty) ...[
                const SizedBox(height: 22),
                _sectionHeader('Latest notice'),
                const SizedBox(height: 8),
                _InfoTile(icon: Icons.campaign_outlined, title: notices.first.title, subtitle: notices.first.message, trailing: notices.first.date),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _bannerChip(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
      );

  Widget _bannerStat(IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(height: 8),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18))),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 10.5)),
          ],
        ),
      );

  Widget _action(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 6),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );

  Widget _sectionHeader(String title, {String? trailing, Color? trailingColor, VoidCallback? onTap}) => Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          if (trailing != null)
            InkWell(
              onTap: onTap,
              child: Text(trailing, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: trailingColor ?? const Color(0xFF4F46E5))),
            ),
        ],
      );
}

/// One fee bill: what it is, when it is due, how much is paid, and what is left.
class _BillTile extends StatelessWidget {
  final FeeRecord record;
  final VoidCallback onTap;
  const _BillTile({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = _billColors[record.status] ?? Colors.black54;
    final progress = record.amount == 0 ? 1.0 : (record.paid / record.amount).clamp(0.0, 1.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(record.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                  child: Text(record.status, style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text('Due ${record.dueDate}', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: progress, minHeight: 6, backgroundColor: const Color(0xFFE9EBF3), valueColor: AlwaysStoppedAnimation(color)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('Paid ₹ ${record.paid} of ₹ ${record.amount}', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                const Spacer(),
                Text(record.due > 0 ? '₹ ${record.due} to pay' : 'Paid', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: record.due > 0 ? const Color(0xFFC62828) : const Color(0xFF2E7D32))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Overall percentage plus one bar per subject, best subjects first.
class _ResultCard extends StatelessWidget {
  final List<SubjectMark> marks;
  final int pct, obtained, full;
  const _ResultCard({required this.marks, required this.pct, required this.obtained, required this.full});

  Color _tone(int p) => p >= 75 ? const Color(0xFF2E7D32) : p >= 50 ? const Color(0xFFEF6C00) : const Color(0xFFC62828);

  @override
  Widget build(BuildContext context) {
    final sorted = [...marks]..sort((a, b) => (b.marks * a.maxMarks).compareTo(a.marks * b.maxMarks));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12)),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 62,
                height: 62,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(width: 62, height: 62, child: CircularProgressIndicator(value: pct / 100, strokeWidth: 7, backgroundColor: const Color(0xFFE9EBF3), valueColor: AlwaysStoppedAnimation(_tone(pct)))),
                    Text('$pct%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$obtained / $full marks', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text('Best: ${sorted.first.subject}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final m in sorted) ...[
            Row(
              children: [
                SizedBox(width: 92, child: Text(m.subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(value: m.maxMarks == 0 ? 0 : m.marks / m.maxMarks, minHeight: 8, backgroundColor: const Color(0xFFE9EBF3), valueColor: AlwaysStoppedAnimation(_tone(m.maxMarks == 0 ? 0 : (m.marks * 100 ~/ m.maxMarks)))),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 52, child: Text('${m.marks}/${m.maxMarks}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String trailing;
  const _InfoTile({required this.icon, required this.title, required this.subtitle, required this.trailing});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/notice_banner.jpg', fit: BoxFit.cover),
                  Container(color: scheme.primary.withValues(alpha: 0.35)),
                  Center(child: Icon(icon, size: 18, color: Colors.white)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: Colors.black54, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(trailing, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: scheme.primary)),
        ],
      ),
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
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3))],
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
      elevation: 1.5,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(14),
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
            elevation: 2,
            shadowColor: Colors.black26,
            borderRadius: BorderRadius.circular(16),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text('${allHomework.length} homework assigned', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
        ),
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

String _dateGroupLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final that = DateTime(d.year, d.month, d.day);
  final diff = today.difference(that).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return formatDMY(d);
}

class _HomeworkGroupedList extends StatelessWidget {
  final List<HomeworkItem> homework;
  const _HomeworkGroupedList({required this.homework});

  @override
  Widget build(BuildContext context) {
    final sorted = [...homework]..sort((a, b) => parseDMY(b.assignedOn).compareTo(parseDMY(a.assignedOn)));
    final grouped = <String, List<HomeworkItem>>{};
    for (final hw in sorted) {
      grouped.putIfAbsent(_dateGroupLabel(parseDMY(hw.assignedOn)), () => []).add(hw);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        for (final entry in grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(entry.key, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).colorScheme.primary)),
          ),
          for (final hw in entry.value) ...[
            _HomeworkRow(homework: hw),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _HomeworkRow extends StatelessWidget {
  final HomeworkItem homework;
  const _HomeworkRow({required this.homework});

  void _openDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: DraggableScrollableSheet(
          initialChildSize: 0.55,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              Text(homework.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 4),
              Text('${homework.subject} · ${homework.teacher} · Due ${homework.dueOn}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 16),
              for (var q = 0; q < homework.questions.length; q++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${q + 1}.', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary, fontSize: 14)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(homework.questions[q], style: const TextStyle(fontSize: 14, height: 1.4))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = parseDMY(homework.dueOn).isBefore(DateTime.now());
    return Material(
      color: const Color(0xFFFCE4E4),
      borderRadius: BorderRadius.circular(14),
      elevation: 1.5,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: () => _openDetails(context),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: done ? scheme.primary : Colors.black38,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(homework.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text('${homework.subject} · Due ${homework.dueOn}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, size: 20, color: Colors.black38),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParentNoticesTab extends ConsumerWidget {
  const _ParentNoticesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(noticeProvider);
    if (notices.isEmpty) {
      return const Center(child: Text('No notices yet.'));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: buildNoticeMasonryColumns(notices),
      ),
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

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to access the app.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              clearSession();
              ref.read(currentUserProvider.notifier).state = null;
              context.go('/login');
            },
            child: const Text('Log out', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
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
          elevation: 1.5,
          shadowColor: Colors.black26,
          borderRadius: BorderRadius.circular(14),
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
          elevation: 2,
          shadowColor: Colors.redAccent.withValues(alpha: 0.4),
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

