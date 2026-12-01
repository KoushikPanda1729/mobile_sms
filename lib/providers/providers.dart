import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/mock_data.dart';
import '../data/school_repository.dart' as repo;
import '../models/models.dart';

final currentUserProvider = StateProvider<AppUser?>((ref) => null);

class HomeworkNotifier extends StateNotifier<List<HomeworkItem>> {
  HomeworkNotifier() : super(kSeedHomework);

  Future<void> add({required String subjectName, required String title, required List<String> questions, required String dueOn, required bool published}) async {
    final created = await repo.createHomework(subjectName: subjectName, title: title, questions: questions, dueOn: dueOn, published: published);
    state = [created, ...state];
  }

  Future<void> update(HomeworkItem existing, {required String subjectName, required String title, required List<String> questions, required String dueOn, required bool published}) async {
    final updated = await repo.updateHomework(existing, subjectName: subjectName, title: title, questions: questions, dueOn: dueOn, published: published);
    state = [for (final h in state) h.id == existing.id ? updated : h];
  }

  Future<void> remove(String id) async {
    await repo.deleteHomework(id);
    state = state.where((h) => h.id != id).toList();
  }
}

final homeworkProvider = StateNotifierProvider<HomeworkNotifier, List<HomeworkItem>>((ref) => HomeworkNotifier());

class NoticeNotifier extends StateNotifier<List<Notice>> {
  NoticeNotifier() : super(kSeedNotices);

  Future<void> add({required String title, required String message}) async {
    final created = await repo.createNotice(title: title, message: message);
    state = [created, ...state];
  }

  Future<void> remove(String id) async {
    await repo.deleteNotice(id);
    state = state.where((n) => n.id != id).toList();
  }
}

final noticeProvider = StateNotifierProvider<NoticeNotifier, List<Notice>>((ref) => NoticeNotifier());

class AttendanceNotifier extends StateNotifier<List<AttendanceDay>> {
  AttendanceNotifier() : super(kSeedAttendance);

  /// Saves the whole class's attendance for [date] in one bulk call.
  Future<void> markToday(String date, Set<int> presentRollNos) async {
    await repo.submitRollCall(date, presentRollNos);
    final withoutToday = state.where((d) => d.date != date).toList();
    state = [AttendanceDay(date: date, presentRollNos: presentRollNos), ...withoutToday];
  }

  /// Sets a single student's status for [date], creating the day's record if needed
  /// and leaving every other student's status on that day untouched.
  Future<void> setStudentStatus(String date, int rollNo, DayStatus status) async {
    await repo.markAttendance(date, rollNo, status);
    final existing = state.firstWhere((d) => d.date == date, orElse: () => AttendanceDay(date: date, presentRollNos: {}));
    final present = {...existing.presentRollNos}..remove(rollNo);
    final leave = {...existing.leaveRollNos}..remove(rollNo);
    if (status == DayStatus.present) present.add(rollNo);
    if (status == DayStatus.leave) leave.add(rollNo);
    final without = state.where((d) => d.date != date).toList();
    state = [AttendanceDay(date: date, presentRollNos: present, leaveRollNos: leave), ...without];
  }
}

final attendanceProvider = StateNotifierProvider<AttendanceNotifier, List<AttendanceDay>>((ref) => AttendanceNotifier());
