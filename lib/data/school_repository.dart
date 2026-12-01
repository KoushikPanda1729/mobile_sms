import '../models/models.dart';
import 'api_client.dart';
import 'mock_data.dart';

final _api = ApiClient.instance;

String isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _capitalize(String s) => s.isEmpty ? s : '${s[0]}${s.substring(1).toLowerCase()}';

/// Resolves which class/section a TEACHER is the class teacher of, then loads
/// that class's data. Returns an error message, or null on success.
Future<String?> loadTeacherSession(Map<String, dynamic> staff) async {
  final sections = asList(await _api.get('/sections'));
  final slots = asList(await _api.get('/timetable?teacherId=${staff['id']}'));
  final taught = {for (final s in slots) s['sectionId'] as String};
  final mine = sections.where((s) => s['classTeacherId'] == staff['id'] || taught.contains(s['id'])).toList();
  if (mine.isEmpty) {
    return 'This teacher is not assigned to any class or timetable period yet. Contact the school office.';
  }
  kMyStaffId = staff['id'] as String;
  kMyStaffName = staff['name'] as String;
  kMySections = [
    for (final s in mine)
      MySection(s['classId'] as String, s['id'] as String, '${s['class']?['name'] ?? ''} - ${s['name']}', s['classTeacherId'] == staff['id']),
  ]..sort((a, b) => a.isClassTeacher == b.isClassTeacher ? a.label.compareTo(b.label) : (a.isClassTeacher ? -1 : 1));
  await switchTeacherSection(kMySections.first);
  return null;
}

String kMyStaffName = '';

/// Loads another class/section for a teacher who takes several.
Future<void> switchTeacherSection(MySection s) =>
    _loadClassScopedData(classId: s.classId, sectionId: s.sectionId, classTeacherName: kMyStaffName);

/// Loads the class/section a PARENT's child belongs to. Returns an error
/// message, or null on success.
Future<String?> loadParentSession(Map<String, dynamic> student) async {
  kMyStaffId = '';
  await _loadClassScopedData(
    classId: student['classId'] as String,
    sectionId: student['sectionId'] as String,
    myStudentId: student['id'] as String,
  );
  return null;
}

Future<void> _loadClassScopedData({
  required String classId,
  required String sectionId,
  String? myStudentId,
  String? classTeacherName,
}) async {
  kClassId = classId;
  kSectionId = sectionId;

  final sectionsFuture = _api.get('/sections');
  // A parent login may only read its own child; a teacher reads the whole section.
  final rosterFuture = myStudentId != null
      ? _api.get('/students/$myStudentId').then((s) => [s as Map<String, dynamic>])
      : _api.get('/students?classId=$classId&sectionId=$sectionId').then(asList);
  final subjectsFuture = _api.get('/subjects');
  final homeworkFuture = _api.get('/homework?classId=$classId&sectionId=$sectionId');
  final noticesFuture = _api.get('/notices');
  final examSetupsFuture = _api.get('/exam-setups');
  final examRoutineFuture = _api.get('/exam-routine?classId=$classId');
  final allocationsFuture = _api.get('/teacher-allocations');
  final marksFuture = _api.get('/marks');
  final timetableFuture = _api.get('/timetable?classId=$classId&sectionId=$sectionId');

  final sections = asList(await sectionsFuture);
  final roster = await rosterFuture;
  final subjects = asList(await subjectsFuture);
  final homework = asList(await homeworkFuture);
  final notices = asList(await noticesFuture);
  final examSetups = asList(await examSetupsFuture);
  final examRoutine = asList(await examRoutineFuture);
  final allocations = asList(await allocationsFuture);
  final allMarks = asList(await marksFuture);
  final timetable = asList(await timetableFuture);

  // Class name / section name / class teacher.
  final mySection = sections.firstWhere((s) => s['id'] == sectionId, orElse: () => roster.isNotEmpty ? roster.first['section'] as Map<String, dynamic> : <String, dynamic>{});
  kClassName = (roster.isNotEmpty ? roster.first['class']['name'] : mySection['class']?['name']) ?? '';
  kSection = (roster.isNotEmpty ? roster.first['section']['name'] : mySection['name']) ?? '';
  kClassTeacher = classTeacherName ?? (mySection['classTeacher']?['name'] as String?) ?? '-';

    // Use the roll numbers the school set in the admin; students without one get the next free numbers (kept unique).
  roster.sort((a, b) {
    final ra = a['rollNo'] as int?, rb = b['rollNo'] as int?;
    if (ra != null && rb != null) return ra.compareTo(rb);
    if (ra != null) return -1;
    if (rb != null) return 1;
    return (a['name'] as String).compareTo(b['name'] as String);
  });
  var nextRoll = roster.fold<int>(0, (m, r) => (r['rollNo'] as int? ?? 0) > m ? r['rollNo'] as int : m) + 1;
  kStudents = [
    for (final r in roster) _studentFromJson(r, (r['rollNo'] as int?) ?? nextRoll++),
  ];
  if (kStudents.isEmpty) {
    throw Exception('This section has no enrolled students yet.');
  }
  kMyChild = kStudents.firstWhere((s) => s.id == myStudentId, orElse: () => kStudents.first);
  final rollNoByStudentId = {for (final s in kStudents) s.id: s.rollNo};

  // Subjects taught to this class.
  final mySubjects = subjects.where((s) => (s['classes'] as List).any((c) => c['classId'] == classId)).toList();
  kSubjects = [for (final s in mySubjects) s['name'] as String];
  subjectIdByName = {for (final s in mySubjects) s['name'] as String: s['id'] as String};
  kFullMarksBySubject = {
    for (final s in mySubjects)
      s['name'] as String: ((s['classes'] as List).firstWhere((c) => c['classId'] == classId)['fullMarks'] as num? ?? s['fullMarks'] as num? ?? 100).toInt(),
  };
  kExams = [for (final e in examSetups) ExamInfo(e['id'] as String, e['examName'] as String)];
  final subjectNameById = {for (final s in subjects) s['id'] as String: s['name'] as String};

  // Homework.
  kSeedHomework = [for (final h in homework) _homeworkFromJson(h)];

  // Notices (school-wide; Notice has no class-scoping field).
  kSeedNotices = [for (final n in notices) _noticeFromJson(n)];

  // Attendance — wide range so a full term's history is covered.
  final from = isoDate(DateTime(DateTime.now().year - 1, 1, 1));
  final to = isoDate(DateTime.now());
  final records = asList(await _api.get('/attendance?classId=$classId&sectionId=$sectionId&from=$from&to=$to'));
  kSeedAttendance = _groupAttendanceByDate(records, rollNoByStudentId);

  // Exam results: pick whichever exam has the most Mark rows for this class's roster.
  final rosterIds = kStudents.map((s) => s.id).toSet();
  final myMarks = allMarks.where((m) => rosterIds.contains(m['studentId'])).toList();
  final countByExam = <String, int>{};
  for (final m in myMarks) {
    final examId = m['examId'] as String;
    countByExam[examId] = (countByExam[examId] ?? 0) + 1;
  }
  if (countByExam.isNotEmpty) {
    final currentExamId = countByExam.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    final exam = examSetups.firstWhere((e) => e['id'] == currentExamId, orElse: () => {'examName': ''});
    kExamResultName = exam['examName'] as String? ?? '';
    final byStudent = <String, List<SubjectMark>>{};
    for (final m in myMarks.where((m) => m['examId'] == currentExamId)) {
      final subjectName = subjectNameById[m['subjectId']] ?? m['subject']?['name'] as String? ?? '-';
      byStudent.putIfAbsent(m['studentId'] as String, () => []).add(
            SubjectMark(subject: subjectName, marks: m['obtained'] as int, maxMarks: m['fullMarks'] as int),
          );
    }
    kExamResults = byStudent;
  } else {
    kExamResultName = '';
    kExamResults = {};
  }

  // Exam routine, with invigilator resolved via TeacherAllocation.
  kExamRoutine = [
    for (final r in examRoutine)
      ExamRoutineRow(
        examName: r['exam']['examName'] as String,
        subject: r['subject']['name'] as String,
        date: formatDMY(DateTime.parse(r['date'] as String)),
        time: r['time'] as String,
        invigilator: _invigilatorFor(allocations, r['examId'] as String, r['subjectId'] as String, classId),
      ),
  ];

  // Fees (parent-only; empty roster for a teacher session since there's no "my child").
  if (myStudentId != null) {
    final fees = asList(await _api.get('/fee-records?studentId=$myStudentId'));
    kFeeRecords = [for (final f in fees) _feeRecordFromJson(f)];
  } else {
    kFeeRecords = [];
  }

  // Weekly timetable.
  final byDay = <String, List<TimetablePeriod>>{};
  for (final slot in timetable) {
    final day = _capitalize(slot['dayOfWeek'] as String);
    byDay.putIfAbsent(day, () => []).add(
          TimetablePeriod(
            period: slot['period']['order'] as int,
            startTime: slot['period']['startTime'] as String,
            endTime: slot['period']['endTime'] as String,
            subject: slot['subject']?['name'] as String? ?? '-',
            teacher: slot['teacher']?['name'] as String? ?? '-',
          ),
        );
  }
  kWeeklyTimetable = byDay;
}

Student _studentFromJson(Map<String, dynamic> j, int rollNo) {
  return Student(
    id: j['id'] as String,
    name: j['name'] as String,
    rollNo: rollNo,
    className: j['class']['name'] as String,
    section: j['section']['name'] as String,
    admissionNo: j['admissionNo'] as String,
    dob: j['dob'] == null ? '-' : formatDMY(DateTime.parse(j['dob'] as String)),
    bloodGroup: j['bloodGroup'] as String? ?? '-',
    fatherName: j['fatherName'] as String? ?? (j['guardianRelation'] == 'Father' || j['guardianRelation'] == null ? (j['guardianName'] as String? ?? '-') : '-'),
    motherName: j['guardianRelation'] == 'Mother' ? (j['guardianName'] as String? ?? '-') : '-',
    contactNumber: j['guardianPhone'] as String? ?? '-',
    address: j['address'] as String? ?? '-',
  );
}

HomeworkItem _homeworkFromJson(Map<String, dynamic> j) {
  final questions = (j['questions'] as List)..sort((a, b) => (a['order'] as int).compareTo(b['order'] as int));
  return HomeworkItem(
    id: j['id'] as String,
    subject: j['subject']['name'] as String,
    title: j['title'] as String,
    questions: [for (final q in questions) q['text'] as String],
    assignedOn: formatDMY(DateTime.parse(j['assignedOn'] as String)),
    dueOn: formatDMY(DateTime.parse(j['dueOn'] as String)),
    teacher: j['teacher']['name'] as String,
    published: j['status'] == 'PUBLISHED',
    classId: j['classId'] as String,
    sectionId: j['sectionId'] as String? ?? '',
    subjectId: j['subjectId'] as String,
    teacherId: j['teacherId'] as String,
  );
}

Notice _noticeFromJson(Map<String, dynamic> j) {
  return Notice(
    id: j['id'] as String,
    title: j['title'] as String,
    message: j['message'] as String? ?? '',
    date: formatDMY(DateTime.parse(j['date'] as String)),
    priority: j['priority'] as String? ?? 'NORMAL',
  );
}

FeeRecord _feeRecordFromJson(Map<String, dynamic> j) {
  final items = (j['items'] as List).map((i) => FeeItem(feeHead: i['label'] as String, amount: i['amount'] as int)).toList();
  final status = j['status'] as String;
  return FeeRecord(
    id: j['id'] as String,
    title: items.length == 1 ? items.first.feeHead : '${items.length} fee heads',
    items: items,
    paid: j['paid'] as int,
    discount: (j['discount'] as num?)?.toInt() ?? 0,
    dueDate: formatDMY(DateTime.parse(j['dueDate'] as String)),
    status: _capitalize(status),
    payments: [
      for (final p in (j['payments'] as List? ?? const []))
        FeePayment(
          amount: (p['amount'] as num).toInt(),
          paidOn: formatDMY(DateTime.parse(p['paidOn'] as String).toLocal()),
          mode: (p['paymentMode'] as String? ?? '-'),
          receiptNo: (p['receiptNo'] as String? ?? '-'),
        ),
    ],
  );
}

String _invigilatorFor(List<Map<String, dynamic>> allocations, String examId, String subjectId, String classId) {
  final match = allocations.where((a) => a['examId'] == examId && a['subjectId'] == subjectId && a['classId'] == classId);
  if (match.isEmpty) return '-';
  return match.first['teacher']?['name'] as String? ?? '-';
}

List<AttendanceDay> _groupAttendanceByDate(List<Map<String, dynamic>> records, Map<String, int> rollNoByStudentId) {
  final byDate = <String, AttendanceDay>{};
  for (final r in records) {
    final rollNo = rollNoByStudentId[r['studentId']];
    if (rollNo == null) continue;
    final dateKey = (r['date'] as String).substring(0, 10);
    final label = formatDMY(DateTime.parse(dateKey));
    final existing = byDate[label] ?? AttendanceDay(date: label, presentRollNos: {}, leaveRollNos: {});
    final present = {...existing.presentRollNos};
    final leave = {...existing.leaveRollNos};
    switch (r['status'] as String) {
      case 'PRESENT':
      case 'LATE':
      case 'HALF_DAY':
        present.add(rollNo);
      case 'LEAVE':
        leave.add(rollNo);
      case 'ABSENT':
        break; // absence is the default (absence of a present/leave entry), nothing to add.
      case 'HOLIDAY':
        continue; // a holiday isn't a per-student attendance fact — leave this day unmarked for this student.
    }
    byDate[label] = AttendanceDay(date: label, presentRollNos: present, leaveRollNos: leave);
  }
  final days = byDate.values.toList()..sort((a, b) => parseDMY(a.date).compareTo(parseDMY(b.date)));
  return days;
}

// ---- Writes (teacher actions) ----

Future<HomeworkItem> createHomework({
  required String subjectName,
  required String title,
  required List<String> questions,
  required String dueOn,
  required bool published,
}) async {
  final body = {
    'classId': kClassId,
    'sectionId': kSectionId,
    'subjectId': subjectIdByName[subjectName],
    'title': title,
    'assignedOn': isoDate(DateTime.now()),
    'dueOn': isoDate(parseDMY(dueOn)),
    'teacherId': kMyStaffId,
    'status': published ? 'PUBLISHED' : 'DRAFT',
    'questions': questions,
  };
  final res = await _api.post('/homework', body) as Map<String, dynamic>;
  return _homeworkFromJson(res);
}

Future<HomeworkItem> updateHomework(HomeworkItem existing, {required String subjectName, required String title, required List<String> questions, required String dueOn, required bool published}) async {
  final body = {
    'subjectId': subjectIdByName[subjectName] ?? existing.subjectId,
    'title': title,
    'dueOn': isoDate(parseDMY(dueOn)),
    'status': published ? 'PUBLISHED' : 'DRAFT',
    'questions': questions,
  };
  final res = await _api.put('/homework/${existing.id}', body) as Map<String, dynamic>;
  return _homeworkFromJson(res);
}

Future<void> deleteHomework(String id) => _api.delete('/homework/$id');

Future<Notice> createNotice({required String title, required String message}) async {
  final body = {
    'title': title,
    'message': message,
    'audienceLabel': '$kClassName - $kSection',
    'date': isoDate(DateTime.now()),
    'priority': 'NORMAL',
  };
  final res = await _api.post('/notices', body) as Map<String, dynamic>;
  return _noticeFromJson(res);
}

Future<void> deleteNotice(String id) => _api.delete('/notices/$id');

/// Bulk roll-call save for a whole day (teacher's "Normal" attendance view).
Future<void> submitRollCall(String dateLabel, Set<int> presentRollNos) async {
  final date = isoDate(parseDMY(dateLabel));
  final rollNoToStudentId = {for (final s in kStudents) s.rollNo: s.id};
  final records = [
    for (final s in kStudents)
      {'studentId': s.id, 'status': presentRollNos.contains(s.rollNo) ? 'PRESENT' : 'ABSENT'},
  ];
  await _api.post('/attendance/roll-call', {'classId': kClassId, 'sectionId': kSectionId, 'date': date, 'records': records});
  // Silence an unused-variable lint if rollNoToStudentId's only consumer above changes shape.
  assert(rollNoToStudentId.isNotEmpty || kStudents.isEmpty);
}

/// Single-cell edit (teacher's "Table" attendance view).
Future<void> markAttendance(String dateLabel, int rollNo, DayStatus status) async {
  final studentId = kStudents.firstWhere((s) => s.rollNo == rollNo).id;
  final date = isoDate(parseDMY(dateLabel));
  const apiStatus = {DayStatus.present: 'PRESENT', DayStatus.absent: 'ABSENT', DayStatus.leave: 'LEAVE'};
  await _api.put('/attendance/mark', {'studentId': studentId, 'date': date, 'status': apiStatus[status]});
}

// ---- Marks entry (teacher) ----

/// Marks already saved for one exam and subject: student id -> marks obtained.
Future<Map<String, int>> fetchSubjectMarks(String examId, String subjectName) async {
  final subjectId = subjectIdByName[subjectName];
  final rows = asList(await _api.get('/marks?examId=$examId'));
  final mine = kStudents.map((s) => s.id).toSet();
  return {
    for (final m in rows)
      if (m['subjectId'] == subjectId && mine.contains(m['studentId'])) m['studentId'] as String: (m['obtained'] as num).toInt(),
  };
}

/// Saves marks for one exam and subject, one student at a time (the server checks each is within the full marks).
/// Returns the ids of students that could not be saved, with the server's reason.
Future<Map<String, String>> saveSubjectMarks(String examId, String subjectName, Map<String, int> marksByStudent) async {
  final subjectId = subjectIdByName[subjectName];
  final failed = <String, String>{};
  for (final e in marksByStudent.entries) {
    try {
      await _api.post('/marks', {
        'studentId': e.key,
        'examId': examId,
        'marks': [
          {'subjectId': subjectId, 'obtained': e.value},
        ],
      });
    } on ApiException catch (err) {
      if (err.message.contains('session expired')) rethrow; // the whole app is signing out
      failed[e.key] = err.message;
    }
  }
  return failed;
}

// ---- Today (Live) attendance ----

/// Today's attendance. [wholeClass] (teacher): every student of the current section, with "NONE" for those not recorded yet.
/// Otherwise (parent): just the child; the server only ever returns the parent's own child.
Future<List<LiveEntry>> fetchLiveToday({required bool wholeClass}) async {
  final today = isoDate(DateTime.now());
  final query = wholeClass ? 'classId=$kClassId&sectionId=$kSectionId&from=$today&to=$today' : 'from=$today&to=$today';
  final rows = asList(await _api.get('/attendance?$query'));
  final byStudent = {for (final r in rows) r['studentId'] as String: r};
  final roster = wholeClass ? kStudents : [kMyChild];
  return [
    for (final s in roster)
      LiveEntry(
        studentId: s.id,
        name: s.name,
        rollNo: s.rollNo,
        status: byStudent[s.id]?['status'] as String? ?? 'NONE',
        checkIn: byStudent[s.id]?['checkInTime'] as String?,
        checkOut: byStudent[s.id]?['checkOutTime'] as String?,
        method: byStudent[s.id]?['method'] as String?,
      ),
  ];
}
