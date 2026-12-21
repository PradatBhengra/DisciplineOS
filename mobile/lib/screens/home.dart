import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui.dart';
import 'attendance.dart';
import 'habits.dart';
import 'more.dart';
import 'tasks.dart';
import 'today.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  static const tabs = [TodayScreen(), HabitsScreen(), AttendanceScreen(), TasksScreen(), MoreScreen()];

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final Widget body;
    if (store.data != null) {
      body = IndexedStack(index: tab, children: tabs);
    } else if (store.loadError != null) {
      body = _LoadError(store);
    } else {
      body = const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading your data…'),
          Text('The free server can take up to a minute to wake up.', style: TextStyle(color: textMuted)),
        ]),
      );
    }
    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Today'),
          NavigationDestination(icon: Icon(Icons.local_fire_department_outlined), selectedIcon: Icon(Icons.local_fire_department), label: 'Habits'),
          NavigationDestination(icon: Icon(Icons.fact_check_outlined), selectedIcon: Icon(Icons.fact_check), label: 'Attendance'),
          NavigationDestination(icon: Icon(Icons.check_circle_outline), selectedIcon: Icon(Icons.check_circle), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.menu), label: 'More'),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError(this.store);
  final AppStore store;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(store.loadError!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: store.load, child: const Text('Try again')),
            TextButton(onPressed: store.logout, child: const Text('Log out')),
          ]),
        ),
      );
}

/// Pull-to-refresh list used by every tab.
class RefreshList extends StatelessWidget {
  const RefreshList({super.key, required this.children, this.title});
  final List<Widget> children;
  final String? title;
  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: StoreScope.of(context).load,
        child: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(title!, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            ),
          ...children,
        ]),
      );
}
