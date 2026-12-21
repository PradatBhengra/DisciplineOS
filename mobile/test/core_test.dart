import 'dart:convert';

import 'package:discipline_os/api.dart';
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
}
