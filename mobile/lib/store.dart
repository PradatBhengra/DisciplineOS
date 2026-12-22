import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api.dart';
import 'models.dart';
import 'week.dart';

/// Where the login token lives. Swappable so tests don't need the device keystore.
abstract class TokenStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  final _s = const FlutterSecureStorage();
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String value) => _s.write(key: key, value: value);
  @override
  Future<void> clear() => _s.deleteAll();
}

/// App state: one bootstrap load, then writes go to the server and patch [data],
/// like the website's app.js. Habit checks and to-do toggles are optimistic.
class AppStore extends ChangeNotifier {
  AppStore(this.api, this.tokens) {
    api.onUnauthorized = logout;
  }

  final Api api;
  final TokenStore tokens;
  AppData? data;
  String userName = '';
  bool loading = false;
  String? loadError;
  final _saving = <String>{};

  bool get signedIn => api.token != null;

  Future<void> restore() async {
    api.token = await tokens.read('token');
    userName = await tokens.read('name') ?? '';
    notifyListeners();
    if (signedIn) await load();
  }

  Future<void> _startSession(Session s) async {
    api.token = s.token;
    userName = s.name;
    await tokens.write('token', s.token);
    await tokens.write('name', s.name);
    notifyListeners();
    await load();
  }

  Future<void> login(String email, String password) async => _startSession(await api.login(email.trim(), password));

  Future<void> register(String name, String email, String password) async =>
      _startSession(await api.register(name.trim(), email.trim(), password));

  Future<void> logout() async {
    api.token = null;
    data = null;
    await tokens.clear();
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      data = await api.bootstrap();
    } on ApiException catch (e) {
      loadError = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  bool isChecked(String habitId, String week, String day) => data?.habitChecks.contains(checkKey(habitId, week, day)) ?? false;

  /// Sets one habit day; returns an error message if the server refused it (the change is undone).
  Future<String?> toggleHabit(String habitId, String week, String day) async {
    final d = data;
    final key = checkKey(habitId, week, day);
    if (d == null || _saving.contains(key)) return null; // ignore taps until the first one is saved
    _saving.add(key);
    final checked = !d.habitChecks.contains(key);
    checked ? d.habitChecks.add(key) : d.habitChecks.remove(key);
    notifyListeners();
    try {
      await api.setHabitCheck(habitId, week, day, checked);
      return null;
    } on ApiException catch (e) {
      checked ? d.habitChecks.remove(key) : d.habitChecks.add(key);
      notifyListeners();
      return e.message;
    } finally {
      _saving.remove(key);
    }
  }

  Future<String?> toggleTodo(Todo t) async {
    t.done = !t.done;
    notifyListeners();
    try {
      await api.update('todos', t.id, {'done': t.done});
      return null;
    } on ApiException catch (e) {
      t.done = !t.done;
      notifyListeners();
      return e.message;
    }
  }

  /// Counts one class. False if an earlier tap on the same subject is still saving, so a double tap counts once.
  Future<bool> markAttendance(String id, String status) async {
    if (!_saving.add(id)) return false;
    try {
      final updated = await api.markAttendance(id, status);
      final list = data!.attendance;
      list[list.indexWhere((a) => a.id == id)] = updated;
      notifyListeners();
      return true;
    } finally {
      _saving.remove(id);
    }
  }

  // shortcut: sends whole counts, so a class marked on the website within the same few seconds is lost;
  // give the server an "unmark" route if that ever matters.
  Future<void> undoMark(String id, String status) {
    final a = data!.attendance.firstWhere((x) => x.id == id);
    return save('attendance', id, {'totalClasses': a.totalClasses - 1, 'attended': a.attended - (status == 'present' ? 1 : 0)},
        data!.attendance, Attendance.fromJson, (x) => x.id);
  }

  /// Creates (id == null) or updates a record, then patches the matching list.
  Future<void> save<T>(String resource, String? id, Map<String, dynamic> body, List<T> list,
      T Function(Map<String, dynamic>) fromJson, String Function(T) idOf) async {
    final json = id == null ? await api.create(resource, body) : await api.update(resource, id, body);
    final item = fromJson(json);
    final i = list.indexWhere((x) => idOf(x) == idOf(item));
    i < 0 ? list.add(item) : list[i] = item;
    notifyListeners();
  }

  Future<void> remove<T>(String resource, String id, List<T> list, String Function(T) idOf) async {
    await api.delete(resource, id);
    list.removeWhere((x) => idOf(x) == id);
    if (resource == 'habits') data!.habitChecks.removeWhere((k) => k.startsWith('${id}_'));
    notifyListeners();
  }
}
