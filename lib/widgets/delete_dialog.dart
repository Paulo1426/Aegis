import 'package:flutter/material.dart';

import '../services/device_usage.dart';

/// `true` papelera, `false` borrado definitivo, `null` cancelar.
Future<bool?> askDeleteMode(
  BuildContext context, {
  required int count,
  required int bytes,
}) => showDialog<bool>(
  context: context,
  builder: (ctx) => AlertDialog(
    title: Text('Borrar $count archivo(s) · ${formatSize(bytes)}'),
    content: const Text(
      'En la papelera se pueden recuperar por un tiempo. El borrado '
      'definitivo no se puede deshacer.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('Cancelar'),
      ),
      TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(ctx).colorScheme.error,
        ),
        onPressed: () => Navigator.pop(ctx, false),
        child: const Text('Eliminar definitivamente'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(ctx, true),
        child: const Text('Dejar en papelera'),
      ),
    ],
  ),
);
