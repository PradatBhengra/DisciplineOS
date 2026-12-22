import 'dart:convert';

import 'package:discipline_os/api.dart';
import 'package:discipline_os/models.dart';
import 'package:discipline_os/store.dart';
import 'package:discipline_os/week.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class MemoryTokens implements TokenStore {
  final map = <String, String>{};
  @override
  Future<String?> read(String key) async => map[key];
  @override
  Future<void> write(String key, String value) async => map[key] = value;
  @override
  Future<void> clear() async => map.clear();
}

final bootstrapJson = {
  'courses': [
    {'id': 'c1', 'name': 'DBMS', 'instructor': 'Rao', 'credits': 4}
  ],
  'marks': [
    {'id': 'm1', 'name': 'DBMS', 'maxMarks': 100, 'quiz1': 10, 'midSem': null, 'total': 10, 'grade': 'D'}
  ],
  'todos': [
    {'id': 't1', 'name': 'Essay', 'deadline': '2026-12-01', 'estimatedHours': 2, 'done': false}
  ],
  'habits': [
    {'id': 'h1', 'name': 'Gym'}
  ],
  'habitChecks': {'h1_2026-12-20_Mon': true},
  'attendance': [
    {'id': 'a1', 'name': 'DBMS', 'totalClasses': 8, 'attended': 5, 'percentage': 63}
  ],
};

AppStore storeWith(Future<http.Response> Function(http.Request) handler) =>
    AppStore(Api(baseUrl: 'https://x.test', client: MockClient(handler)), MemoryTokens())..api.token = 't';

void main() {
  group('week keys match the server (Sunday of the week)', () {
    test('a Tuesday maps to the Sunday before it', () {
      expect(weekKey(DateTime(2026, 12, 22)), '2026-12-20');
      expect(todayName(DateTime(2026, 12, 22)), 'Tue');
    });
    test('a Sunday is its own week start', () => expect(weekKey(DateTime(2026, 12, 20)), '2026-12-20'));
    test('offsets cross month and year boundaries', () {
      expect(weekKey(DateTime(2026, 12, 31), 1), '2027-01-03');
      expect(weekKey(DateTime(2026, 3, 3), -1), '2026-02-22');
    });
  });

  test('bootstrap parses every tracker and keeps server-computed numbers', () async {
    final store = storeWith((req) async {
      expect(req.headers['Authorization'], 'Bearer t');
      return http.Response(jsonEncode(bootstrapJson), 200);
    });
    await store.load();
    final d = store.data!;
    expect(d.marks.single.grade, 'D');
    expect(d.marks.single.parts['midSem'], isNull);
    expect(d.attendance.single.percentage, 63);
    expect(store.isChecked('h1', '2026-12-20', 'Mon'), isTrue);
    expect(d.todos.single.estimatedHours, 2);
  });

  test('server error message is shown, not a generic one', () async {
    final store = storeWith((_) async => http.Response(jsonEncode({'message': 'Task name is required'}), 400));
    await expectLater(store.api.create('todos', {}), throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Task name is required')));
  });

  test('a refused habit check is undone', () async {
    var calls = 0;
    final store = storeWith((req) async {
      calls++;
      return req.url.path == '/api/data' ? http.Response(jsonEncode(bootstrapJson), 200) : http.Response('{"message":"nope"}', 500);
    });
    await store.load();
    final err = await store.toggleHabit('h1', '2026-12-20', 'Tue');
    expect(err, 'nope');
    expect(store.isChecked('h1', '2026-12-20', 'Tue'), isFalse);
    expect(calls, 2);
  });

  test('a 401 logs the user out', () async {
    final store = storeWith((_) async => http.Response('{"message":"expired"}', 401));
    await store.load();
    expect(store.signedIn, isFalse);
    expect(store.loadError, contains('log in again'));
  });

  test('a missing server address gives a clear error', () async {
    final api = Api(baseUrl: '');
    await expectLater(api.bootstrap(), throwsA(isA<ApiException>()));
  });

  test('attendance advice says how many classes to attend or can be missed', () {
    String advice(int attended, int total) =>
        Attendance(id: 'a', name: 'X', attended: attended, totalClasses: total, percentage: total == 0 ? 0 : (attended / total * 100).round()).advice;
    expect(advice(17, 25), 'Attend the next 7 to reach 75%'); // 24/32 is exactly 75%
    expect(advice(2, 3), 'Attend the next class to reach 75%');
    expect(advice(18, 22), 'Can miss 2 and stay at 75%'); // 18/24
    expect(advice(3, 4), "Can't miss the next class");
    expect(advice(56, 75), "Can't miss the next class"); // 74.67% shows as 75%
    expect(advice(0, 0), 'No classes yet');
  });

  test('deadlines read as days, not raw dates', () {
    final now = DateTime(2026, 12, 22, 23, 30);
    expect(dueLabel('2026-12-21', now), (text: 'Overdue 1 day', overdue: true));
    expect(dueLabel('2026-12-12', now), (text: 'Overdue 10 days', overdue: true));
    expect(dueLabel('2026-12-22', now), (text: 'Due today', overdue: false));
    expect(dueLabel('2026-12-23', now), (text: 'Due tomorrow', overdue: false));
    expect(dueLabel('2026-12-24', now), (text: 'Thu, in 2 days', overdue: false));
    expect(dueLabel('2027-01-04', now), (text: '4 Jan 2027', overdue: false));
    expect(dueLabel('', now), (text: '', overdue: false));
  });

  test('a double tap marks one class, and undo puts the counts back', () async {
    var total = 8, attended = 5, marks = 0;
    http.Response subject() => http.Response(
        jsonEncode({'id': 'a1', 'name': 'DBMS', 'totalClasses': total, 'attended': attended, 'percentage': (attended / total * 100).round()}), 200);
    final store = storeWith((req) async {
      if (req.url.path.endsWith('/data')) return http.Response(jsonEncode(bootstrapJson), 200);
      if (req.url.path.endsWith('/mark')) {
        marks++;
        total++;
        attended++;
        return subject();
      }
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      total = body['totalClasses'] as int;
      attended = body['attended'] as int;
      return subject();
    });
    await store.load();
    expect(await Future.wait([store.markAttendance('a1', 'present'), store.markAttendance('a1', 'present')]), [true, false]);
    expect(marks, 1);
    expect(store.data!.attendance.single.totalClasses, 9);
    await store.undoMark('a1', 'present');
    expect((store.data!.attendance.single.attended, store.data!.attendance.single.totalClasses), (5, 8));
  });
}
