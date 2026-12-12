import 'package:firebase_core/firebase_core.dart';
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
  try {
    // En Android lee android/app/google-services.json; sin ese archivo el
    // inicio de sesión con Google/correo no funciona, pero el resto de la
    // app sigue igual (no hace falta Firebase para nada más).
    await Firebase.initializeApp();
  } catch (_) {
    // Sigue sin cuenta: los botones de Google/Correo mostrarán el error.
  }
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
