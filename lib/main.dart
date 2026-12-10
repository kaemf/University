import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'services/app_group.dart';
import 'services/background.dart';
import 'services/notifications.dart';
import 'state/app_state.dart';
import 'ui/theme.dart';
import 'screens/group_select_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // iOS: share data with the WidgetKit extension via an App Group.
  // Harmless on Android (ignored there).
  await configureWidgetAppGroup();
  await initializeDateFormatting('uk');
  await Notifications.init();
  await Background.init();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..bootstrap(),
      child: const ZtuApp(),
    ),
  );
}

class ZtuApp extends StatelessWidget {
  const ZtuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'University',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      themeMode: ThemeMode.dark,
      home: const _Root(),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final (signedIn, hasGroup) = context
        .select<AppState, (bool, bool)>((s) => (s.signedIn, s.groupId != null));
    if (!signedIn) return const LoginScreen();
    if (!hasGroup) return const GroupSelectScreen();
    return const HomeScreen();
  }
}
