import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('aegis/ram');

/// Tema elegido por el usuario (claro/oscuro/sistema). Un solo notifier
/// global basta: la app no tiene árbol de providers, y así cualquier
/// pantalla puede escucharlo con un ValueListenableBuilder.
final themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.system);

/// Lee el tema guardado (si hay) antes de construir la app.
Future<void> loadThemeMode() async {
  try {
    final raw = await _channel.invokeMethod<String>('getThemeMode');
    themeModeNotifier.value = _parse(raw);
  } catch (_) {
    // Sin canal nativo (o primer arranque): se queda en "sistema".
  }
}

Future<void> setThemeMode(ThemeMode mode) async {
  themeModeNotifier.value = mode;
  try {
    await _channel.invokeMethod('setThemeMode', {'mode': _encode(mode)});
  } catch (_) {
    // No persistió, pero el cambio en memoria ya se ve.
  }
}

ThemeMode _parse(String? raw) => switch (raw) {
  'light' => ThemeMode.light,
  'dark' => ThemeMode.dark,
  _ => ThemeMode.system,
};

String _encode(ThemeMode mode) => switch (mode) {
  ThemeMode.light => 'light',
  ThemeMode.dark => 'dark',
  ThemeMode.system => 'system',
};
