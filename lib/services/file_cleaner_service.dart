import 'dart:math' show min;

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/cleanable_file.dart';

/// Qué pasó al pedir borrar/mandar a papelera.
enum CleanOutcome { done, needsPermission, error }

class CleanResult {
  final CleanOutcome outcome;
  final String message;
  const CleanResult(this.outcome, this.message);
}

/// Módulo 3: limpiador de fotos/video vía MediaStore (`photo_manager`).
///
/// Los filtros de grandes y duplicados miran solo fotos y video. El audio y
/// los documentos se listan aparte ([loadSharedFiles]) con "Acceso a todos los
/// archivos".
/// Resultado a partir de cuántos archivos confirmó el sistema: si el usuario
/// cancela el diálogo de Android, la lista llega vacía.
CleanResult deleteResult(int affected, int requested, {required bool toTrash}) {
  if (affected == 0) {
    return const CleanResult(
      CleanOutcome.error,
      'Cancelado: no se borró nada.',
    );
  }
  return CleanResult(
    CleanOutcome.done,
    '$affected de $requested archivo(s) ${toTrash ? 'movidos a la papelera' : 'borrados'}.',
  );
}

const _channel = MethodChannel('aegis/ram');

/// Un audio o documento del almacenamiento compartido.
typedef SharedFile = ({int id, String path, int size, DateTime modified});

/// [kind]: 'audio', 'documents', 'compressed' u 'others'.
/// `null` si falta "Acceso a todos los archivos".
Future<List<SharedFile>?> loadSharedFiles({required String kind}) async {
  final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
    'sharedFiles',
    {'kind': kind},
  );
  return rows
      ?.map(
        (r) => (
          id: r['id']! as int,
          path: r['path']! as String,
          size: r['size']! as int,
          modified: DateTime.fromMillisecondsSinceEpoch(r['modified']! as int),
        ),
      )
      .toList();
}

Future<CleanResult> deleteSharedFiles(
  List<int> ids, {
  required bool toTrash,
}) async {
  final affected =
      await _channel.invokeMethod<int>('deleteFiles', {
        'ids': ids,
        'toTrash': toTrash,
      }) ??
      0;
  return deleteResult(affected, ids.length, toTrash: toTrash);
}

Future<void> openFilesAccess() => _channel.invokeMethod('openFilesAccess');

class FileCleanerService {
  static const _pageSize = 500;

  Future<PermissionState> requestPermission() =>
      PhotoManager.requestPermissionExtend();

  Future<bool> hasPermission() async {
    final state = await PhotoManager.requestPermissionExtend();
    return state.isAuth || state.hasAccess;
  }

  /// Carga todas las fotos/videos con su tamaño ya resuelto, por páginas para
  /// poder informar el avance.
  Future<List<CleanableFile>> loadAll({
    void Function(int done, int total)? onProgress,
  }) async {
    final count = await PhotoManager.getAssetCount();
    final files = <CleanableFile>[];
    for (var start = 0; start < count; start += _pageSize) {
      final assets = await PhotoManager.getAssetListRange(
        start: start,
        end: min(start + _pageSize, count),
      );
      for (final asset in assets) {
        try {
          files.add(
            CleanableFile(
              asset: asset,
              sizeBytes: await asset.fileSize,
              date: asset.createDateTime,
            ),
          );
        } catch (_) {
          // Un archivo ilegible no debe impedir ver los demás.
        }
      }
      onProgress?.call(min(start + _pageSize, count), count);
    }
    return files;
  }

  /// Archivos de más de [thresholdMb] MB (default 50).
  List<CleanableFile> largerThan(
    List<CleanableFile> files, {
    double thresholdMb = 50,
  }) {
    return files.where((f) => f.sizeMb >= thresholdMb).toList()
      ..sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
  }

  /// Duplicados exactos: agrupa primero por tamaño (barato) y solo calcula
  /// hash MD5 del contenido dentro de cada grupo con más de un archivo del
  /// mismo tamaño — evita hashear toda la galería. Devuelve todos menos el
  /// más viejo de cada grupo duplicado (ese se asume el "original" a
  /// conservar).
  Future<List<CleanableFile>> duplicates(List<CleanableFile> files) async {
    final bySize = <int, List<CleanableFile>>{};
    for (final f in files) {
      if (f.sizeBytes == 0) continue;
      bySize.putIfAbsent(f.sizeBytes, () => []).add(f);
    }

    final result = <CleanableFile>[];
    for (final group in bySize.values) {
      if (group.length < 2) continue;
      final byHash = <String, List<CleanableFile>>{};
      for (final f in group) {
        try {
          final file = await f.asset.file;
          if (file == null) continue;
          // Por partes: un video de varios GB no entra en memoria.
          final hash = (await md5.bind(file.openRead()).first).toString();
          byHash.putIfAbsent(hash, () => []).add(f);
        } catch (_) {
          // Ilegible: no se puede asegurar que sea duplicado, se conserva.
        }
      }
      for (final dupGroup in byHash.values) {
        if (dupGroup.length < 2) continue;
        dupGroup.sort((a, b) => a.date.compareTo(b.date));
        result.addAll(dupGroup.skip(1)); // conserva el más viejo (original)
      }
    }
    return result;
  }

  /// Borra [selected]. Con [toTrash] los manda a la papelera del sistema
  /// (recuperable ~30 días, Android 11+); si no, borrado definitivo.
  /// En ambos casos Android pide una confirmación del sistema que agrupa
  /// todo el lote en un solo diálogo (scoped storage, Android 11+).
  Future<CleanResult> delete(
    List<CleanableFile> selected, {
    required bool toTrash,
  }) async {
    if (selected.isEmpty) {
      return const CleanResult(CleanOutcome.error, 'Nada seleccionado.');
    }
    if (!await hasPermission()) {
      return const CleanResult(
        CleanOutcome.needsPermission,
        'Falta permiso de fotos/video.',
      );
    }
    final assets = selected.map((f) => f.asset).toList();
    try {
      final affected = toTrash
          ? await PhotoManager.editor.android.moveToTrash(assets)
          : await PhotoManager.editor.deleteWithIds(
              assets.map((a) => a.id).toList(),
            );
      return deleteResult(affected.length, assets.length, toTrash: toTrash);
    } catch (e) {
      return CleanResult(CleanOutcome.error, 'Falló: $e');
    }
  }
}
