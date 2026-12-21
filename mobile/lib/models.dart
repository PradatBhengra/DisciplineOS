// Shapes returned by the current server (see server/src/models). Computed fields
// (mark total/grade, attendance percentage) come from the server, never the app.

num? _num(Object? v) => v is num ? v : null;

class Session {
  Session(this.token, this.name);
  factory Session.fromJson(dynamic j) => Session(j['token'] as String, (j['user']?['name'] as String?) ?? '');
  final String token;
  final String name;
}

class Course {
  Course({required this.id, required this.name, this.instructor = '', this.credits = 0});
  factory Course.fromJson(Map<String, dynamic> j) => Course(
      id: j['id'] as String, name: j['name'] as String, instructor: (j['instructor'] as String?) ?? '', credits: _num(j['credits']) ?? 0);
  final String id, name, instructor;
  final num credits;
}

class Mark {
  Mark({required this.id, required this.name, this.maxMarks = 0, this.parts = const {}, this.total = 0, this.grade = 'N/A'});
  static const partNames = {'quiz1': 'Quiz 1', 'midSem': 'Mid Sem', 'quiz2': 'Quiz 2', 'assignment': 'Assignment', 'endSem': 'End Sem'};
  factory Mark.fromJson(Map<String, dynamic> j) => Mark(
        id: j['id'] as String,
        name: j['name'] as String,
        maxMarks: _num(j['maxMarks']) ?? 0,
        parts: {for (final k in partNames.keys) k: _num(j[k])},
        total: _num(j['total']) ?? 0,
        grade: (j['grade'] as String?) ?? 'N/A',
      );
  final String id, name, grade;
  final num maxMarks, total;
  final Map<String, num?> parts;
}

class Todo {
  Todo({required this.id, required this.name, this.deadline = '', this.estimatedHours, this.done = false});
  factory Todo.fromJson(Map<String, dynamic> j) => Todo(
      id: j['id'] as String,
      name: j['name'] as String,
      deadline: (j['deadline'] as String?) ?? '',
      estimatedHours: _num(j['estimatedHours']),
      done: j['done'] == true);
  final String id, name, deadline;
  final num? estimatedHours;
  bool done;
}

class Habit {
  Habit({required this.id, required this.name});
  factory Habit.fromJson(Map<String, dynamic> j) => Habit(id: j['id'] as String, name: j['name'] as String);
  final String id, name;
}

class Attendance {
  Attendance({required this.id, required this.name, this.totalClasses = 0, this.attended = 0, this.percentage = 0});
  factory Attendance.fromJson(Map<String, dynamic> j) => Attendance(
      id: j['id'] as String,
      name: j['name'] as String,
      totalClasses: (_num(j['totalClasses']) ?? 0).toInt(),
      attended: (_num(j['attended']) ?? 0).toInt(),
      percentage: (_num(j['percentage']) ?? 0).toInt());
  final String id, name;
  final int totalClasses, attended, percentage;
}

class AppData {
  AppData({required this.courses, required this.marks, required this.todos, required this.habits, required this.habitChecks, required this.attendance});
  factory AppData.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
        ((j[key] as List?) ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();
    final checks = (j['habitChecks'] as Map?) ?? const {};
    return AppData(
      courses: list('courses', Course.fromJson),
      marks: list('marks', Mark.fromJson),
      todos: list('todos', Todo.fromJson),
      habits: list('habits', Habit.fromJson),
      habitChecks: {for (final e in checks.entries) if (e.value == true) e.key as String},
      attendance: list('attendance', Attendance.fromJson),
    );
  }
  final List<Course> courses;
  final List<Mark> marks;
  final List<Todo> todos;
  final List<Habit> habits;

  /// Keys `habitId_weekKey_day` for checked days, same as the website.
  final Set<String> habitChecks;
  final List<Attendance> attendance;
}
