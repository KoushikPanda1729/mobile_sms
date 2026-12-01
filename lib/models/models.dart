enum Role { parent, teacher }

enum DayStatus { present, absent, leave }

class AppUser {
  final String name;
  final Role role;
  const AppUser({required this.name, required this.role});
}

class Student {
  final String id;
  final String name;
  final int rollNo;
  final String className;
  final String section;
  final String admissionNo;
  final String dob;
  final String bloodGroup;
  final String fatherName;
  final String motherName;
  final String contactNumber;
  final String address;
  const Student({
    required this.id,
    required this.name,
    required this.rollNo,
    required this.className,
    required this.section,
    required this.admissionNo,
    required this.dob,
    required this.bloodGroup,
    required this.fatherName,
    required this.motherName,
    required this.contactNumber,
    required this.address,
  });
}

class HomeworkItem {
  final String id;
  final String subject;
  final String title;
  final List<String> questions;
  final String assignedOn;
  final String dueOn;
  final String teacher;
  final bool published;
  // Backend foreign keys, kept so an edit can round-trip to the API without
  // re-resolving them from display strings.
  final String classId;
  final String sectionId;
  final String subjectId;
  final String teacherId;
  const HomeworkItem({
    required this.id,
    required this.subject,
    required this.title,
    required this.questions,
    required this.assignedOn,
    required this.dueOn,
    required this.teacher,
    required this.published,
    required this.classId,
    required this.sectionId,
    required this.subjectId,
    required this.teacherId,
  });
}

class Notice {
  final String id;
  final String title;
  final String message;
  final String date;
  final String priority; // HIGH | NORMAL | LOW
  const Notice({
    required this.id,
    required this.title,
    required this.message,
    required this.date,
    this.priority = 'NORMAL',
  });
}

class AttendanceDay {
  final String date;
  final Set<int> presentRollNos;
  final Set<int> leaveRollNos;
  const AttendanceDay({required this.date, required this.presentRollNos, this.leaveRollNos = const {}});
}

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatDMY(DateTime d) => '${d.day} ${_monthNames[d.month - 1]} ${d.year}';

DateTime parseDMY(String s) {
  final parts = s.split(' ');
  final day = int.parse(parts[0]);
  final month = _monthNames.indexOf(parts[1]) + 1;
  final year = int.parse(parts[2]);
  return DateTime(year, month, day);
}

class TimetablePeriod {
  final int period;
  final String startTime;
  final String endTime;
  final String subject;
  final String teacher;
  const TimetablePeriod({
    required this.period,
    required this.startTime,
    required this.endTime,
    required this.subject,
    required this.teacher,
  });
}

class SubjectMark {
  final String subject;
  final int marks;
  final int maxMarks;
  const SubjectMark({required this.subject, required this.marks, required this.maxMarks});
}

class FeeItem {
  final String feeHead;
  final int amount;
  const FeeItem({required this.feeHead, required this.amount});
}

/// One instalment paid against a bill (it has its own receipt number).
class FeePayment {
  final int amount;
  final String paidOn;
  final String mode;
  final String receiptNo;
  const FeePayment({required this.amount, required this.paidOn, required this.mode, required this.receiptNo});
}

class FeeRecord {
  final String id;
  final String title;
  final List<FeeItem> items;
  final int paid;
  final int discount;
  final String dueDate;
  final String status; // Paid, Due, Overdue, Partial
  final List<FeePayment> payments;
  const FeeRecord({
    required this.id,
    required this.title,
    required this.items,
    required this.paid,
    required this.dueDate,
    required this.status,
    this.discount = 0,
    this.payments = const [],
  });

  int get gross => items.fold(0, (sum, i) => sum + i.amount);
  int get amount => gross - discount; // what the parent has to pay after any discount
  int get due => amount - paid;
}

class ExamRoutineRow {
  final String examName;
  final String subject;
  final String date;
  final String time;
  final String invigilator;
  const ExamRoutineRow({
    required this.examName,
    required this.subject,
    required this.date,
    required this.time,
    required this.invigilator,
  });
}

/// One student's attendance today, as the school's card machine and teachers record it.
class LiveEntry {
  final String studentId, name;
  final int? rollNo;
  final String status; // PRESENT, LATE, ABSENT, LEAVE, HALF_DAY, HOLIDAY, or NONE when nothing is recorded yet
  final String? checkIn, checkOut, method;
  const LiveEntry({required this.studentId, required this.name, this.rollNo, required this.status, this.checkIn, this.checkOut, this.method});

  bool get arrived => status == 'PRESENT' || status == 'LATE' || status == 'HALF_DAY';
  bool get inSchool => arrived && checkOut == null;
}
