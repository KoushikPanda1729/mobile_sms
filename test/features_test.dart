import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skm_app/data/api_client.dart';
import 'package:skm_app/data/mock_data.dart';
import 'package:skm_app/data/school_repository.dart';
import 'package:skm_app/models/models.dart';
import 'package:skm_app/pdf/pdf_docs.dart';

const _student = Student(
  id: 's1', name: 'Sakil Ahamed', rollNo: 3, className: 'Class I', section: 'A', admissionNo: 'AAAY26AI31',
  dob: '1 Jan 2019', bloodGroup: 'B+', fatherName: 'F', motherName: 'M', contactNumber: '9', address: 'x',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => dotenv.testLoad(fileInput: 'API_BASE_URL=http://test.local'));

  group('401 handling', () {
    test('signed-in 401 signs the app out', () async {
      var signedOut = 0;
      ApiClient.onUnauthorized = () => signedOut++;
      ApiClient.instance.token = 'abc';
      await http.runWithClient(() async {
        await expectLater(ApiClient.instance.get('/students'), throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('session expired'))));
      }, () => MockClient((_) async => http.Response(jsonEncode({'error': 'Invalid or expired token'}), 401)));
      expect(signedOut, 1);
      expect(ApiClient.instance.token, isNull);
    });

    test('wrong password at login (401, no token) keeps the server message and does not sign out', () async {
      var signedOut = 0;
      ApiClient.onUnauthorized = () => signedOut++;
      ApiClient.instance.token = null;
      await http.runWithClient(() async {
        await expectLater(ApiClient.instance.post('/auth/login', {}), throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Invalid credentials')));
      }, () => MockClient((_) async => http.Response(jsonEncode({'error': 'Invalid credentials'}), 401)));
      expect(signedOut, 0);
    });

    test('a normal 200 does nothing special', () async {
      var signedOut = 0;
      ApiClient.onUnauthorized = () => signedOut++;
      ApiClient.instance.token = 'abc';
      final r = await http.runWithClient(() => ApiClient.instance.get('/x'), () => MockClient((_) async => http.Response('[]', 200)));
      expect(r, isEmpty);
      expect(signedOut, 0);
    });
  });

  group('marks entry', () {
    test('saves each student, reports the ones the server refuses', () async {
      subjectIdByName = {'Maths': 'sub1'};
      ApiClient.instance.token = 'abc';
      final calls = <Map<String, dynamic>>[];
      final failed = await http.runWithClient(() => saveSubjectMarks('ex1', 'Maths', {'s1': 90, 's2': 120}), () => MockClient((req) async {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            calls.add(body);
            return body['studentId'] == 's2'
                ? http.Response(jsonEncode({'error': 'obtained: Marks must be a whole number from 0 to 100'}), 400)
                : http.Response('[]', 200);
          }));
      expect(calls.length, 2);
      expect(calls.first['marks'], [{'subjectId': 'sub1', 'obtained': 90}]);
      expect(failed.keys, ['s2']);
      expect(failed['s2'], contains('0 to 100'));
    });

    test('loads only this class\'s marks for the chosen subject', () async {
      subjectIdByName = {'Maths': 'sub1'};
      kStudents = [_student];
      ApiClient.instance.token = 'abc';
      final saved = await http.runWithClient(() => fetchSubjectMarks('ex1', 'Maths'), () => MockClient((_) async => http.Response(jsonEncode([
            {'studentId': 's1', 'subjectId': 'sub1', 'obtained': 77},
            {'studentId': 's1', 'subjectId': 'other', 'obtained': 10},
            {'studentId': 'zzz', 'subjectId': 'sub1', 'obtained': 5},
          ]), 200)));
      expect(saved, {'s1': 77});
    });
  });

  group('today (live) attendance', () {
    const other = Student(
      id: 's2', name: 'Anika', rollNo: 4, className: 'Class I', section: 'A', admissionNo: 'X2',
      dob: '-', bloodGroup: '-', fatherName: '-', motherName: '-', contactNumber: '-', address: '-',
    );
    final rows = jsonEncode([
      {'studentId': 's1', 'status': 'LATE', 'checkInTime': '10:05', 'checkOutTime': null, 'method': 'RFID'},
    ]);

    test('teacher sees every student, "NONE" for those with no record', () async {
      kStudents = [_student, other];
      kClassId = 'c';
      kSectionId = 's';
      ApiClient.instance.token = 'abc';
      Uri? asked;
      final list = await http.runWithClient(() => fetchLiveToday(wholeClass: true), () => MockClient((req) async {
            asked = req.url;
            return http.Response(rows, 200);
          }));
      expect(asked!.queryParameters.keys, containsAll(['classId', 'sectionId', 'from', 'to']));
      expect(list.map((e) => e.status), ['LATE', 'NONE']);
      expect(list.first.checkIn, '10:05');
      expect(list.first.inSchool, isTrue); // arrived and not checked out
      expect(list.last.arrived, isFalse);
    });

    test('parent asks only for today and gets just the child', () async {
      kMyChild = _student;
      ApiClient.instance.token = 'abc';
      Uri? asked;
      final list = await http.runWithClient(() => fetchLiveToday(wholeClass: false), () => MockClient((req) async {
            asked = req.url;
            return http.Response('[]', 200);
          }));
      expect(asked!.queryParameters.containsKey('classId'), isFalse);
      expect(list.single.status, 'NONE');
      expect(list.single.studentId, 's1');
    });

    test('checked-out student is no longer in school', () {
      const e = LiveEntry(studentId: 'x', name: 'n', status: 'PRESENT', checkIn: '09:00', checkOut: '15:30');
      expect(e.arrived, isTrue);
      expect(e.inSchool, isFalse);
    });
  });

  group('fee bill', () {
    test('discount lowers what is due', () {
      const r = FeeRecord(id: 'f', title: 't', items: [FeeItem(feeHead: 'Tuition', amount: 1000)], paid: 300, dueDate: '1 Jan 2026', status: 'Partial', discount: 200);
      expect(r.amount, 800);
      expect(r.due, 500);
    });
  });

  group('PDFs', () {
    setUp(() {
      kExamResults = {'s1': const [SubjectMark(subject: 'Maths', marks: 90, maxMarks: 100)]};
      kExamResultName = 'Annual';
      kSeedAttendance = [];
      kExamRoutine = [const ExamRoutineRow(examName: 'Annual', subject: 'Maths', date: '5 Dec 2026', time: '10:00', invigilator: 'T')];
    });

    for (final c in <String, Future<List<int>> Function()>{
      'receipt': () async => (await buildFeeReceipt(
              const FeeRecord(id: 'f', title: 't', items: [FeeItem(feeHead: 'Tuition', amount: 1000)], paid: 500, dueDate: '1 Jan 2026', status: 'Partial'),
              const FeePayment(amount: 500, paidOn: '2 Jan 2026', mode: 'Cash', receiptNo: 'R-1'),
              _student))
          .save(),
      'report card': () async => (await buildReportCard(_student)).save(),
      'admit card': () async => (await buildAdmitCard(_student, 'Annual')).save(),
    }.entries) {
      test('${c.key} makes a real PDF', () async {
        final bytes = await c.value();
        expect(bytes.length, greaterThan(1500));
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      });
    }
  });
}
