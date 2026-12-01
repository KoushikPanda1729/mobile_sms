import '../../data/school_repository.dart';
import '../../data/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/notice_card.dart';
import '../parent/exams_screen.dart';
import '../../widgets/home_parts.dart';
import '../../widgets/live_attendance.dart';
import 'marks_entry_screen.dart';
import '../parent/timetable_screen.dart';

class TeacherShell extends ConsumerStatefulWidget {
  const TeacherShell({super.key});

  @override
  ConsumerState<TeacherShell> createState() => _TeacherShellState();
}

class _TeacherShellState extends ConsumerState<TeacherShell> {
  int _index = 0;
  int _classVersion = 0; // bumped only AFTER a class has fully loaded, so tabs never rebuild on half-loaded data
  String? _switchingTo; // class name shown on the loading overlay while a switch is in flight

  static const _titles = [
    'Home',
    'Attendance',
    'Homework',
    'Notices',
    'Profile',
  ];

  Future<void> _pickSection() async {
    final picked = await showModalBottomSheet<MySection>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Choose class', style: TextStyle(fontWeight: FontWeight.bold))),
            for (final s in kMySections)
              ListTile(
                leading: Icon(s.sectionId == kSectionId ? Icons.check_circle : Icons.circle_outlined),
                title: Text(s.label),
                subtitle: Text(s.isClassTeacher ? 'Class teacher' : 'Subject teacher'),
                onTap: () => Navigator.of(c).pop(s),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked.sectionId == kSectionId || _switchingTo != null) return;
    setState(() => _switchingTo = picked.label);
    try {
      await Future.wait([switchTeacherSection(picked), Future.delayed(const Duration(milliseconds: 500))]);
      ref.invalidate(homeworkProvider);
      ref.invalidate(noticeProvider);
      ref.invalidate(attendanceProvider);
      if (mounted) setState(() => _classVersion++);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not load class: $e')));
    } finally {
      if (mounted) setState(() => _switchingTo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          TextButton.icon(
            icon: Icon(kMySections.length > 1 ? Icons.swap_horiz : Icons.school_outlined),
            label: Text('$kClassName - $kSection'),
            onPressed: kMySections.length > 1 && _switchingTo == null ? _pickSection : null,
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.primary, disabledForegroundColor: Colors.black87),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          IndexedStack(
            key: ValueKey(_classVersion), // new class loaded -> rebuild every tab with fresh data
            index: _index,
            children: [
              _TeacherHomeTab(userName: user?.name ?? 'Teacher', onOpenTab: (i) => setState(() => _index = i)),
              const _TeacherAttendanceTab(),
              const _TeacherHomeworkTab(),
              const _TeacherNoticesTab(),
              _TeacherProfileTab(userName: user?.name ?? 'Teacher'),
            ],
          ),
          if (_switchingTo != null)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.white.withValues(alpha: 0.85),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 36, height: 36, child: CircularProgressIndicator(strokeWidth: 3)),
                      const SizedBox(height: 14),
                      Text('Loading $_switchingTo…', style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      const Text('Fetching students, homework and attendance', style: TextStyle(fontSize: 12, color: Colors.black54)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_available_outlined),
            selectedIcon: Icon(Icons.event_available),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Homework',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: 'Notices',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _TeacherHomeTab extends ConsumerWidget {
  final String userName;
  final void Function(int tab) onOpenTab; // 1 = Attendance, 2 = Homework
  const _TeacherHomeTab({required this.userName, required this.onOpenTab});

  void _open(BuildContext context, Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homework = ref.watch(homeworkProvider);
    final notices = ref.watch(noticeProvider);
    final isClassTeacher = kMySections.any((s) => s.sectionId == kSectionId && s.isClassTeacher);
    final name = kMyStaffName.isEmpty ? userName : kMyStaffName;
    final initials = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).map((p) => p[0]).take(2).join().toUpperCase();
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final today = days[DateTime.now().weekday - 1];
    final periods = [...(kWeeklyTimetable[today] ?? const <TimetablePeriod>[])]..sort((a, b) => a.period.compareTo(b.period));

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        homeBanner(
          context,
          initials: initials.isEmpty ? 'T' : initials,
          hello: 'Welcome back',
          name: name,
          chips: ['$kClassName - $kSection', isClassTeacher ? 'Class teacher' : 'Subject teacher'],
          stats: [
            bannerStat(Icons.groups_outlined, 'Students', '${kStudents.length}'),
            bannerStat(Icons.menu_book_outlined, 'Homework', '${homework.length}'),
            bannerStat(Icons.campaign_outlined, 'Notices', '${notices.length}'),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LiveClassSummary(onTap: () => onOpenTab(1)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  quickAction(Icons.fact_check_outlined, 'Roll call', const Color(0xFF00897B), () => onOpenTab(1)),
                  quickAction(Icons.edit_note_outlined, 'Marks', const Color(0xFF4F46E5), () => _open(context, const MarksEntryScreen())),
                  quickAction(Icons.schedule_outlined, 'Timetable', const Color(0xFF1E88E5), () => _open(context, const TimetableScreen())),
                  quickAction(Icons.description_outlined, 'Exams', const Color(0xFFEF6C00), () => _open(context, const ExamsScreen())),
                ],
              ),
              if (periods.isNotEmpty) ...[
                const SizedBox(height: 22),
                sectionHeader("Today's classes · $today", trailing: 'Full timetable', onTap: () => _open(context, const TimetableScreen())),
                const SizedBox(height: 8),
                for (final p in periods) ...[
                  infoRow(Icons.schedule, const Color(0xFF1E88E5), '${p.subject}  ·  Period ${p.period}', 'with ${p.teacher}', trailing: '${p.startTime} - ${p.endTime}'),
                  const SizedBox(height: 8),
                ],
              ],
              if (homework.isNotEmpty) ...[
                const SizedBox(height: 14),
                sectionHeader('Recent homework', trailing: 'See all', onTap: () => onOpenTab(2)),
                const SizedBox(height: 8),
                for (final h in homework.take(3)) ...[
                  infoRow(Icons.menu_book_outlined, const Color(0xFFEF6C00), h.title, '${h.subject} · ${h.published ? 'Published' : 'Draft'}', trailing: 'Due ${h.dueOn}'),
                  const SizedBox(height: 8),
                ],
              ],
              if (notices.isNotEmpty) ...[
                const SizedBox(height: 14),
                sectionHeader('Latest notice'),
                const SizedBox(height: 8),
                infoRow(Icons.campaign_outlined, const Color(0xFF8E24AA), notices.first.title, notices.first.message, trailing: notices.first.date),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _TeacherProfileTab extends ConsumerStatefulWidget {
  final String userName;
  const _TeacherProfileTab({required this.userName});

  @override
  ConsumerState<_TeacherProfileTab> createState() => _TeacherProfileTabState();
}

class _TeacherProfileTabState extends ConsumerState<_TeacherProfileTab> {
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
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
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
        content: const Text(
          'You will need to sign in again to access the app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              clearSession();
              ref.read(currentUserProvider.notifier).state = null;
              context.go('/login');
            },
            child: const Text(
              'Log out',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = widget.userName
        .trim()
        .split(RegExp(r'\s+'))
        .map((p) => p[0])
        .take(2)
        .join()
        .toUpperCase();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: scheme.primary,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.userName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const Text(
                'Teacher',
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.school_outlined, color: scheme.primary),
            ),
            title: Text('$kClassName - $kSection'),
            subtitle: Text('${kStudents.length} students · Class teacher'),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          elevation: 1.5,
          shadowColor: Colors.black26,
          borderRadius: BorderRadius.circular(14),
          child: Column(
            children: [
              _ProfileOptionTile(
                icon: Icons.help_outline,
                title: 'Help & Support',
                subtitle: 'Contact the school office',
                onTap: () => _showInfoDialog(
                  'Help & Support',
                  'For any queries, contact the school office at +91 33 2500 1234 or visit during office hours, 9 AM - 3 PM, Monday to Saturday.',
                ),
              ),
              const Divider(height: 1, indent: 56),
              _ProfileOptionTile(
                icon: Icons.info_outline,
                title: 'About',
                subtitle: 'App version & school info',
                onTap: () => _showInfoDialog(
                  'About',
                  'Saptagram Kishalaya Mission\nTeacher App · Version 1.0.0',
                ),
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
                  Text(
                    'Log out',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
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
  const _ProfileOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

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
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: scheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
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

enum _AttendanceView { live, list, table }

class _TeacherAttendanceTab extends ConsumerStatefulWidget {
  const _TeacherAttendanceTab();

  @override
  ConsumerState<_TeacherAttendanceTab> createState() =>
      _TeacherAttendanceTabState();
}

class _TeacherAttendanceTabState extends ConsumerState<_TeacherAttendanceTab> {
  _AttendanceView _view = _AttendanceView.live;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: _ViewToggle(
            view: _view,
            onChanged: (v) => setState(() => _view = v),
          ),
        ),
        Expanded(
          child: switch (_view) {
            _AttendanceView.live => const LiveClassList(),
            _AttendanceView.list => const _NormalAttendanceView(),
            _AttendanceView.table => const _AttendanceRegisterTable(),
          },
        ),
      ],
    );
  }
}

class _ViewToggle extends StatelessWidget {
  final _AttendanceView view;
  final ValueChanged<_AttendanceView> onChanged;
  const _ViewToggle({required this.view, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F1EE),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _segment(
              context,
              'Live',
              Icons.sensors,
              _AttendanceView.live,
              scheme,
            ),
          ),
          Expanded(
            child: _segment(
              context,
              'Normal',
              Icons.view_agenda_outlined,
              _AttendanceView.list,
              scheme,
            ),
          ),
          Expanded(
            child: _segment(
              context,
              'Table',
              Icons.grid_on_outlined,
              _AttendanceView.table,
              scheme,
            ),
          ),
        ],
      ),
    );
  }

  Widget _segment(
    BuildContext context,
    String label,
    IconData icon,
    _AttendanceView value,
    ColorScheme scheme,
  ) {
    final selected = view == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : Colors.black54,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.black54,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NormalAttendanceView extends ConsumerStatefulWidget {
  const _NormalAttendanceView();

  @override
  ConsumerState<_NormalAttendanceView> createState() =>
      _NormalAttendanceViewState();
}

class _NormalAttendanceViewState extends ConsumerState<_NormalAttendanceView> {
  late Set<int> _present;
  final _today = formatDMY(kToday);

  @override
  void initState() {
    super.initState();
    final attendance = ref.read(attendanceProvider);
    final existing = attendance.where((d) => d.date == _today);
    _present = existing.isNotEmpty
        ? {...existing.first.presentRollNos}
        : {for (final s in kStudents) s.rollNo};
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _today,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '${_present.length}/${kStudents.length} present',
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final s in kStudents)
                CheckboxListTile(
                  value: _present.contains(s.rollNo),
                  title: Text(s.name),
                  subtitle: Text(
                    'Roll ${s.rollNo} · ${_present.contains(s.rollNo) ? 'Present' : 'Absent'}',
                    style: TextStyle(
                      color: _present.contains(s.rollNo)
                          ? Colors.green.shade700
                          : Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onChanged: (v) {
                    final messenger = ScaffoldMessenger.of(context);
                    setState(() {
                      if (v == true) {
                        _present.add(s.rollNo);
                      } else {
                        _present.remove(s.rollNo);
                      }
                    });
                    ref
                        .read(attendanceProvider.notifier)
                        .markToday(_today, _present)
                        .catchError((e) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('Failed to save: $e')),
                          );
                        });
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

const _rowH = 40.0;
const _dayColW = 30.0;
const _totalColW = 28.0;
const _nameColW = 118.0;

class _AttendanceRegisterTable extends ConsumerStatefulWidget {
  const _AttendanceRegisterTable();

  @override
  ConsumerState<_AttendanceRegisterTable> createState() =>
      _AttendanceRegisterTableState();
}

class _AttendanceRegisterTableState
    extends ConsumerState<_AttendanceRegisterTable> {
  int _monthOffset = 0;

  @override
  Widget build(BuildContext context) {
    final attendance = ref.watch(attendanceProvider);
    final view = DateTime(kToday.year, kToday.month + _monthOffset, 1);
    final year = view.year;
    final month = view.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final days = List.generate(daysInMonth, (i) => i + 1);

    final allDates = attendance.map((d) => parseDMY(d.date)).toList();
    final minMonth = allDates.isEmpty
        ? view
        : allDates.reduce((a, b) => a.isBefore(b) ? a : b);
    final maxMonth = allDates.isEmpty
        ? view
        : allDates.reduce((a, b) => a.isAfter(b) ? a : b);
    final canGoBack = DateTime(
      year,
      month,
    ).isAfter(DateTime(minMonth.year, minMonth.month));
    final canGoForward = DateTime(
      year,
      month,
    ).isBefore(DateTime(maxMonth.year, maxMonth.month));

    final byDate = {for (final d in attendance) parseDMY(d.date): d};
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    DayStatus? statusOn(int rollNo, int day) {
      final rec = byDate[DateTime(year, month, day)];
      if (rec == null) return null;
      if (rec.leaveRollNos.contains(rollNo)) return DayStatus.leave;
      if (rec.presentRollNos.contains(rollNo)) return DayStatus.present;
      return DayStatus.absent;
    }

    int studentTotal(int rollNo, DayStatus status) =>
        days.where((d) => statusOn(rollNo, d) == status).length;
    int dayTotal(int day, DayStatus status) =>
        kStudents.where((s) => statusOn(s.rollNo, day) == status).length;

    Future<void> editCell(int rollNo, int day) async {
      final date = DateTime(year, month, day);
      if (date.isAfter(kToday)) return;
      final choice = await showModalBottomSheet<DayStatus>(
        context: context,
        builder: (context) => SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: const Text('Present'),
                onTap: () => Navigator.of(context).pop(DayStatus.present),
              ),
              ListTile(
                leading: const Icon(Icons.cancel, color: Colors.redAccent),
                title: const Text('Absent'),
                onTap: () => Navigator.of(context).pop(DayStatus.absent),
              ),
              ListTile(
                leading: const Icon(Icons.event_busy, color: Colors.blue),
                title: const Text('Leave'),
                onTap: () => Navigator.of(context).pop(DayStatus.leave),
              ),
            ],
          ),
        ),
      );
      if (choice != null) {
        try {
          await ref
              .read(attendanceProvider.notifier)
              .setStudentStatus(formatDMY(date), rollNo, choice);
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
          }
        }
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: canGoBack
                    ? () => setState(() => _monthOffset--)
                    : null,
              ),
              Expanded(
                child: Text(
                  '${monthNames[month - 1]} $year',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: canGoForward
                    ? () => setState(() => _monthOffset++)
                    : null,
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pinned Roll/Name column.
                  Column(
                    children: [
                      Container(
                        height: _rowH - 4,
                        width: _nameColW,
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          'Student',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                      for (final s in kStudents)
                        Container(
                          height: _rowH,
                          width: _nameColW,
                          alignment: Alignment.centerLeft,
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: Colors.black12),
                            ),
                          ),
                          child: Text(
                            '${s.rollNo}. ${s.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      Container(
                        height: _rowH,
                        width: _nameColW,
                        alignment: Alignment.centerLeft,
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: Colors.black26, width: 1.2),
                          ),
                        ),
                        child: const Text(
                          'Present / day',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              for (final d in days)
                                Container(
                                  height: _rowH - 4,
                                  width: _dayColW,
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$d',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                              Container(
                                height: _rowH - 4,
                                width: _totalColW,
                                alignment: Alignment.center,
                                child: const Text(
                                  'P',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ),
                              Container(
                                height: _rowH - 4,
                                width: _totalColW,
                                alignment: Alignment.center,
                                child: const Text(
                                  'A',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ),
                              Container(
                                height: _rowH - 4,
                                width: _totalColW,
                                alignment: Alignment.center,
                                child: const Text(
                                  'L',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          for (final s in kStudents)
                            Row(
                              children: [
                                for (final d in days)
                                  _RegisterCell(
                                    status: statusOn(s.rollNo, d),
                                    isSunday:
                                        DateTime(year, month, d).weekday ==
                                        DateTime.sunday,
                                    onTap: () => editCell(s.rollNo, d),
                                  ),
                                Container(
                                  height: _rowH,
                                  width: _totalColW,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      top: BorderSide(color: Colors.black12),
                                    ),
                                  ),
                                  child: Text(
                                    '${studentTotal(s.rollNo, DayStatus.present)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                ),
                                Container(
                                  height: _rowH,
                                  width: _totalColW,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      top: BorderSide(color: Colors.black12),
                                    ),
                                  ),
                                  child: Text(
                                    '${studentTotal(s.rollNo, DayStatus.absent)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ),
                                Container(
                                  height: _rowH,
                                  width: _totalColW,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      top: BorderSide(color: Colors.black12),
                                    ),
                                  ),
                                  child: Text(
                                    '${studentTotal(s.rollNo, DayStatus.leave)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          Row(
                            children: [
                              for (final d in days)
                                Container(
                                  height: _rowH,
                                  width: _dayColW,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      top: BorderSide(
                                        color: Colors.black26,
                                        width: 1.2,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    '${dayTotal(d, DayStatus.present)}',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              Container(
                                height: _rowH,
                                width: _totalColW * 3,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: Colors.black26,
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Wrap(
            spacing: 16,
            alignment: WrapAlignment.center,
            children: [
              _LegendChip(color: Colors.green, label: 'Present'),
              _LegendChip(color: Colors.redAccent, label: 'Absent'),
              _LegendChip(color: Colors.blue, label: 'Leave'),
            ],
          ),
        ),
      ],
    );
  }
}

class _RegisterCell extends StatelessWidget {
  final DayStatus? status;
  final bool isSunday;
  final VoidCallback onTap;
  const _RegisterCell({
    required this.status,
    required this.isSunday,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isSunday) {
      return Container(
        height: _rowH,
        width: _dayColW,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFFF0F1EE),
          border: Border(top: BorderSide(color: Colors.black12)),
        ),
        child: const Text(
          '—',
          style: TextStyle(fontSize: 11, color: Colors.black38),
        ),
      );
    }
    final Color color;
    final String letter;
    switch (status) {
      case DayStatus.present:
        color = Colors.green;
        letter = 'P';
      case DayStatus.absent:
        color = Colors.redAccent;
        letter = 'A';
      case DayStatus.leave:
        color = Colors.blue;
        letter = 'L';
      case null:
        color = Colors.black26;
        letter = '·';
    }
    return InkWell(
      onTap: onTap,
      child: Container(
        height: _rowH,
        width: _dayColW,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: status == null ? null : color.withValues(alpha: 0.12),
          border: const Border(top: BorderSide(color: Colors.black12)),
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendChip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }
}

IconData _subjectIconFor(String subject) {
  switch (subject) {
    case 'Mathematics':
      return Icons.calculate_outlined;
    case 'Science':
      return Icons.science_outlined;
    case 'English':
      return Icons.menu_book_outlined;
    case 'Bengali':
      return Icons.translate_outlined;
    default:
      return Icons.auto_stories_outlined;
  }
}

class _TeacherHomeworkTab extends ConsumerWidget {
  const _TeacherHomeworkTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final homework = ref.watch(homeworkProvider);
    return Scaffold(
      body: homework.isEmpty
          ? const Center(child: Text('No homework yet. Tap + to add.'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      const Expanded(
                        flex: 3,
                        child: Text(
                          'HOMEWORK',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.black45,
                          ),
                        ),
                      ),
                      const Expanded(
                        flex: 2,
                        child: Text(
                          'STATUS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.black45,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 56,
                        child: Text(
                          'ACTIONS',
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.visible,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.black45.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: homework.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final hw = homework[i];
                      final messenger = ScaffoldMessenger.of(context);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: scheme.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _subjectIconFor(hw.subject),
                                      color: scheme.primary,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          hw.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          '${hw.subject} · ${hw.questions.length}q · Due ${hw.dueOn}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      (hw.published
                                              ? Colors.green
                                              : Colors.orange)
                                          .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  hw.published ? 'Published' : 'Draft',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: hw.published
                                        ? Colors.green.shade800
                                        : Colors.orange.shade800,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 56,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: () => showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      builder: (context) =>
                                          _AddHomeworkSheet(existing: hw),
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: () => showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Delete homework?'),
                                        content: Text(
                                          '"${hw.title}" will be removed.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(context).pop(),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () {
                                              Navigator.of(context).pop();
                                              ref
                                                  .read(
                                                    homeworkProvider.notifier,
                                                  )
                                                  .remove(hw.id)
                                                  .catchError((e) {
                                                    messenger.showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Failed to delete: $e',
                                                        ),
                                                      ),
                                                    );
                                                  });
                                            },
                                            child: const Text(
                                              'Delete',
                                              style: TextStyle(
                                                color: Colors.redAccent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.delete_outline,
                                        size: 16,
                                        color: Colors.redAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (context) => const _AddHomeworkSheet(),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _AddHomeworkSheet extends ConsumerStatefulWidget {
  final HomeworkItem? existing;
  const _AddHomeworkSheet({this.existing});

  @override
  ConsumerState<_AddHomeworkSheet> createState() => _AddHomeworkSheetState();
}

class _AddHomeworkSheetState extends ConsumerState<_AddHomeworkSheet> {
  late String _subject = widget.existing?.subject ?? kSubjects.first;
  late final _titleController = TextEditingController(
    text: widget.existing?.title ?? '',
  );
  late final _dueController = TextEditingController(
    text: widget.existing?.dueOn ?? '',
  );
  late final List<TextEditingController> _questionControllers =
      widget.existing == null || widget.existing!.questions.isEmpty
      ? [TextEditingController()]
      : [
          for (final q in widget.existing!.questions)
            TextEditingController(text: q),
        ];
  late bool _publishNow = widget.existing?.published ?? true;
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _dueController.dispose();
    for (final c in _questionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final questions = _questionControllers
        .map((c) => c.text.trim())
        .where((q) => q.isNotEmpty)
        .toList();
    if (_titleController.text.trim().isEmpty || questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a title and at least one question.')),
      );
      return;
    }
    final existing = widget.existing;
    final dueOn = _dueController.text.trim().isEmpty
        ? (existing?.dueOn ?? formatDMY(kToday))
        : _dueController.text.trim();
    setState(() => _submitting = true);
    try {
      if (existing != null) {
        await ref
            .read(homeworkProvider.notifier)
            .update(
              existing,
              subjectName: _subject,
              title: _titleController.text.trim(),
              questions: questions,
              dueOn: dueOn,
              published: _publishNow,
            );
      } else {
        await ref
            .read(homeworkProvider.notifier)
            .add(
              subjectName: _subject,
              title: _titleController.text.trim(),
              questions: questions,
              dueOn: dueOn,
              published: _publishNow,
            );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _submitting = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            controller: scrollController,
            children: [
              Text(
                widget.existing == null ? 'Add Homework' : 'Edit Homework',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: '$kClassName - $kSection',
                decoration: const InputDecoration(
                  labelText: 'Class',
                  border: OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: '$kClassName - $kSection',
                    child: Text('$kClassName - $kSection'),
                  ),
                ],
                onChanged: null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _subject,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final s in kSubjects)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setState(() => _subject = v!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _dueController,
                decoration: const InputDecoration(
                  labelText: 'Due on (e.g. 30 Sep 2026)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Questions',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _questionControllers.add(TextEditingController()),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Question'),
                  ),
                ],
              ),
              for (var i = 0; i < _questionControllers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 14, right: 6),
                        child: Text('${i + 1}.'),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _questionControllers[i],
                          decoration: InputDecoration(
                            hintText: 'Question ${i + 1}',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      if (_questionControllers.length > 1)
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () =>
                              setState(() => _questionControllers.removeAt(i)),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Publish now'),
                subtitle: const Text(
                  'Off keeps it as a draft, parents won\'t see it.',
                ),
                value: _publishNow,
                onChanged: (v) => setState(() => _publishNow = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _submitting
                          ? 'Saving…'
                          : (widget.existing == null
                                ? 'Add Homework'
                                : 'Save Changes'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeacherNoticesTab extends ConsumerWidget {
  const _TeacherNoticesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(noticeProvider);
    final messenger = ScaffoldMessenger.of(context);
    return Scaffold(
      body: notices.isEmpty
          ? const Center(child: Text('No notices yet. Tap + to add.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: buildNoticeMasonryColumns(
                  notices,
                  onDelete: (n) => ref
                      .read(noticeProvider.notifier)
                      .remove(n.id)
                      .catchError((e) {
                        messenger.showSnackBar(
                          SnackBar(content: Text('Failed to delete: $e')),
                        );
                      }),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: () => _openAddNoticeSheet(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openAddNoticeSheet(BuildContext context, WidgetRef ref) {
    final titleController = TextEditingController();
    final messageController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Add Notice',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: messageController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Message',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  if (titleController.text.trim().isEmpty ||
                      messageController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(content: Text('Add a title and message.')),
                    );
                    return;
                  }
                  try {
                    await ref
                        .read(noticeProvider.notifier)
                        .add(
                          title: titleController.text.trim(),
                          message: messageController.text.trim(),
                        );
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                  } catch (e) {
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        SnackBar(content: Text('Failed to add: $e')),
                      );
                    }
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Add Notice'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
