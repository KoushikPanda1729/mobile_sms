import '../models/models.dart';

/// Populated after login by school_repository.dart's loadParentSession() /
/// loadTeacherSession(), scoped to the logged-in user's class/section. Every
/// screen in this app reads these as plain globals rather than fetching its
/// own data, so they must be fully populated before the app navigates away
/// from the login screen.
String kClassName = '';
String kSection = '';
String kClassTeacher = '-';
List<String> kSubjects = [];

// Internal ids needed to write back to the backend (not shown in the UI).
String kClassId = '';
String kSectionId = '';
String kMyStaffId = '';
/// Every section a teacher takes (class teacher of it, or has a period in its timetable).
class MySection {
  final String classId, sectionId, label;
  final bool isClassTeacher;
  const MySection(this.classId, this.sectionId, this.label, this.isClassTeacher);
}
List<MySection> kMySections = [];
Map<String, String> subjectIdByName = {};

List<Student> kStudents = [];
late Student kMyChild;

List<HomeworkItem> kSeedHomework = [];
List<Notice> kSeedNotices = [];
List<AttendanceDay> kSeedAttendance = [];
List<ExamRoutineRow> kExamRoutine = [];
String kExamResultName = '';
List<FeeRecord> kFeeRecords = [];
Map<String, List<SubjectMark>> kExamResults = {};
Map<String, List<TimetablePeriod>> kWeeklyTimetable = {};

DateTime get kToday => DateTime.now();

/// Exams the school has set up (used by the teacher's marks entry).
class ExamInfo {
  final String id, name;
  const ExamInfo(this.id, this.name);
}
List<ExamInfo> kExams = [];
/// Full marks of each subject for this class (the class's own setting, else the subject's).
Map<String, int> kFullMarksBySubject = {};
