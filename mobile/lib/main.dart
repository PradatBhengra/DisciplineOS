import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'demo.dart';
import 'screens/home.dart';
import 'screens/login.dart';
import 'store.dart';
import 'ui.dart';

void main() {
  final store = AppStore(demoMode ? Api(baseUrl: 'https://demo', client: demoClient()) : Api(), SecureTokenStore());
  runApp(DisciplineApp(store: store));
  store.restore();
}

class DisciplineApp extends StatelessWidget {
  const DisciplineApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: MaterialApp(
          title: 'Discipline OS',
          debugShowCheckedModeBanner: false,
          theme: appTheme,
          home: Builder(builder: (context) => StoreScope.of(context).signedIn ? const HomeShell() : const LoginScreen()),
        ),
      );
}
