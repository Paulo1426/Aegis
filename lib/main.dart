import 'package:flutter/material.dart';

import 'screens/home_menu_screen.dart';
import 'screens/permissions_screen.dart';
import 'services/device_usage.dart';
import 'services/theme_mode_service.dart';
import 'theme/palais_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firstRun = false;
  try {
    firstRun = await isFirstRun();
  } catch (_) {
    // Sin respuesta nativa se entra directo al menú.
  }
  await loadThemeMode();
  runApp(MyApp(firstRun: firstRun));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.firstRun = false});

  final bool firstRun;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) => MaterialApp(
        title: 'Aegis',
        debugShowCheckedModeBanner: false,
        theme: PalaisTheme.light,
        darkTheme: PalaisTheme.dark,
        themeMode: mode,
        home: firstRun ? const PermissionsScreen() : const HomeMenuScreen(),
      ),
    );
  }
}
