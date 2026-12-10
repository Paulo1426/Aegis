import 'package:flutter/services.dart';

const _channel = MethodChannel('aegis/ram');

/// (paquete, actividad, tipo de evento, ms desde época). Tipos de
/// `UsageEvents.Event`: 1 en primer plano, 2 sale de él, 26 apagado.
typedef UsageEvent = (String, String, int, int);

/// Milisegundos en primer plano de cada paquete entre [from] y [to].
Map<String, int> foregroundTimes(List<UsageEvent> events, int from, int to) {
  final total = <String, int>{};
  final open = <String, Set<String>>{};
  final since = <String, int>{};
  final seen = <(String, String)>{};
  void close(String package, int time) {
    total[package] = (total[package] ?? 0) + time - (since[package] ?? from);
  }

  for (final (package, activity, type, time) in events) {
    if (type == 26) {
      for (final p in open.keys) {
        if (open[p]!.isNotEmpty) close(p, time);
      }
      open.clear();
      continue;
    }
    final active = open.putIfAbsent(package, () => {});
    final first = seen.add((package, activity));
    if (type == 1) {
      if (active.isEmpty) since[package] = time;
      active.add(activity);
    } else if (active.remove(activity)) {
      if (active.isEmpty) close(package, time);
    } else if (first && active.isEmpty && !total.containsKey(package)) {
      // Ya estaba abierta cuando empezó la ventana.
      total[package] = time - from;
    }
  }
  for (final p in open.keys) {
    if (open[p]!.isNotEmpty) close(p, to);
  }
  return total;
}

/// Tiempo en pantalla por app en las últimas [window] horas; null sin
/// "Acceso a datos de uso".
Future<Map<String, int>?> loadForegroundTimes({
  Duration window = const Duration(hours: 6),
}) async {
  final to = DateTime.now().millisecondsSinceEpoch;
  final from = to - window.inMilliseconds;
  final raw = await _channel.invokeListMethod<List<Object?>>('usageEvents', {
    'since': from,
  });
  if (raw == null) return null;
  return foregroundTimes(
    [
      for (final e in raw)
        (e[0]! as String, e[1]! as String, e[2]! as int, e[3]! as int),
    ],
    from,
    to,
  );
}
