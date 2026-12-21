import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'week.dart';

/// Build with --dart-define=DEMO=true to try the app with made-up data and no server.
const demoMode = bool.fromEnvironment('DEMO');

/// A pretend server for demo mode only. Mirrors the real API's shapes, including
/// the numbers the real server computes (mark total/grade, attendance %).
http.Client demoClient() {
  final now = DateTime.now();
  final wk = weekKey(now);
  final today = dateKey(now);
  String daysFromNow(int n) => dateKey(now.add(Duration(days: n)));
  var nextId = 100;

  final db = <String, List<Map<String, dynamic>>>{
    'courses': [
      {'id': 'c1', 'name': 'DBMS', 'instructor': 'Dr. Rao', 'credits': 4},
      {'id': 'c2', 'name': 'Operating Systems', 'instructor': 'Prof. Iyer', 'credits': 4},
      {'id': 'c3', 'name': 'Computer Networks', 'instructor': 'Dr. Sen', 'credits': 3},
    ],
    'marks': [
      {'id': 'm1', 'name': 'DBMS', 'maxMarks': 100, 'quiz1': 8, 'midSem': 24, 'quiz2': 9, 'assignment': 9, 'endSem': null},
      {'id': 'm2', 'name': 'Operating Systems', 'maxMarks': 100, 'quiz1': 6, 'midSem': 17, 'quiz2': null, 'assignment': 8, 'endSem': null},
    ],
    'todos': [
      {'id': 't1', 'name': 'Finish DBMS assignment', 'deadline': daysFromNow(2), 'estimatedHours': 3, 'done': false},
      {'id': 't2', 'name': 'Revise OS notes', 'deadline': daysFromNow(-1), 'estimatedHours': 2, 'done': false},
      {'id': 't3', 'name': 'CN lab record', 'deadline': daysFromNow(5), 'estimatedHours': null, 'done': false},
      {'id': 't4', 'name': 'Submit internship form', 'deadline': today, 'estimatedHours': 1, 'done': true},
    ],
    'habits': [
      {'id': 'h1', 'name': 'Read 20 pages'},
      {'id': 'h2', 'name': 'Gym'},
      {'id': 'h3', 'name': 'Sleep by 11pm'},
    ],
    'attendance': [
      {'id': 'a1', 'name': 'DBMS', 'totalClasses': 22, 'attended': 18},
      {'id': 'a2', 'name': 'Operating Systems', 'totalClasses': 25, 'attended': 17},
      {'id': 'a3', 'name': 'Computer Networks', 'totalClasses': 20, 'attended': 18},
    ],
  };
  final checks = <String>{
    for (final d in ['Sun', 'Mon']) ...['h1_${wk}_$d', 'h3_${wk}_$d'],
    'h2_${wk}_Mon',
  };

  // Same rules as server/src/models/Mark.js and AttendanceSubject.js
  Map<String, dynamic> computed(String res, Map<String, dynamic> d) {
    if (res == 'marks') {
      final total = ['quiz1', 'midSem', 'quiz2', 'assignment', 'endSem'].fold<num>(0, (s, k) => s + ((d[k] as num?) ?? 0));
      final max = (d['maxMarks'] as num?) ?? 0;
      final pct = max > 0 ? total / max * 100 : 0;
      final grade = max <= 0 ? 'N/A' : pct >= 75 ? 'A' : pct >= 60 ? 'B' : pct >= 45 ? 'C' : pct > 0 ? 'D' : 'F';
      return {...d, 'total': total, 'grade': grade};
    }
    if (res == 'attendance') {
      final total = (d['totalClasses'] as num?) ?? 0;
      return {...d, 'percentage': total > 0 ? ((d['attended'] as num) / total * 100).round() : 0};
    }
    return d;
  }

  http.Response ok(Object body, [int status = 200]) => http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

  return MockClient((req) async {
    await Future<void>.delayed(const Duration(milliseconds: 250)); // feel like a network
    final parts = req.url.path.replaceFirst('/api/', '').split('/');
    final body = req.body.isEmpty ? <String, dynamic>{} : jsonDecode(req.body) as Map<String, dynamic>;
    final res = parts[0];

    if (res == 'auth') return ok({'token': 'demo', 'user': {'name': (body['name'] as String?) ?? 'Demo Student'}});
    if (res == 'data') {
      return ok({
        for (final e in db.entries) e.key: [for (final d in e.value) computed(e.key, d)],
        'habitChecks': {for (final c in checks) c: true},
      });
    }
    final list = db[res];
    if (list == null) return ok({'message': 'Not found'}, 404);
    if (parts.length == 1 && req.method == 'POST') {
      final doc = {...body, 'id': 'n${nextId++}'};
      list.add(doc);
      return ok(computed(res, doc), 201);
    }
    final i = list.indexWhere((d) => d['id'] == parts[1]);
    if (i < 0) return ok({'message': 'Not found'}, 404);
    if (parts.length == 3 && parts[2] == 'checks') {
      final key = checkKey(parts[1], body['weekKey'] as String, body['day'] as String);
      body['checked'] == true ? checks.add(key) : checks.remove(key);
      return ok({'key': key, 'checked': body['checked']});
    }
    if (parts.length == 3 && parts[2] == 'mark') {
      final d = list[i];
      d['totalClasses'] = (d['totalClasses'] as num) + 1;
      if (body['status'] == 'present') d['attended'] = (d['attended'] as num) + 1;
      return ok(computed(res, d));
    }
    if (req.method == 'PUT') {
      list[i] = {...list[i], ...body};
      return ok(computed(res, list[i]));
    }
    if (req.method == 'DELETE') {
      list.removeAt(i);
      return ok({'id': parts[1], 'deleted': true});
    }
    return ok({'message': 'Not supported in demo'}, 400);
  });
}
