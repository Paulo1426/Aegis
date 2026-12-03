import 'package:crypto/crypto.dart';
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
/// Alcance: solo fotos y video indexados por la galería (MediaStore). NO
/// cubre documentos, APKs descargados ni carpetas de otras apps (WhatsApp
/// Documents, etc.) — eso necesitaría `MANAGE_EXTERNAL_STORAGE` (acceso a
/// todos los archivos, con revisión especial de Play Store) o el shell de
/// Shizuku (`find`/`rm`), ninguno implementado todavía. Documentado también
/// en ESPECIFICACION.md.
class FileCleanerService {
  /// shortcut: tope de 2000 assets más recientes por corrida, para no
  /// bloquear la UI resolviendo fileSize (una llamada async por archivo)
  /// en una galería de decenas de miles de fotos. Subir si hace falta.
  static const _maxAssets = 2000;

  Future<PermissionState> requestPermission() =>
      PhotoManager.requestPermissionExtend();

  Future<bool> hasPermission() async {
    final state = await PhotoManager.requestPermissionExtend();
    return state.isAuth || state.hasAccess;
  }

  /// Carga hasta [_maxAssets] fotos/videos con su tamaño ya resuelto.
  Future<List<CleanableFile>> loadAll() async {
    final count = await PhotoManager.getAssetCount();
    final assets = await PhotoManager.getAssetListRange(
      start: 0,
      end: count > _maxAssets ? _maxAssets : count,
    );
    final files = <CleanableFile>[];
    for (final asset in assets) {
      final size = await asset.fileSize;
      files.add(CleanableFile(
        asset: asset,
        sizeBytes: size,
        date: asset.createDateTime,
      ));
    }
    return files;
  }

  /// Archivos más viejos que [months] meses (default 10, lo pedido).
  List<CleanableFile> olderThan(List<CleanableFile> files, {int months = 10}) {
    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month - months, now.day);
    return files.where((f) => f.date.isBefore(cutoff)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Archivos de más de [thresholdMb] MB (default 50).
  List<CleanableFile> largerThan(List<CleanableFile> files,
      {double thresholdMb = 50}) {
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
        final file = await f.asset.file;
        if (file == null) continue;
        final hash = md5.convert(await file.readAsBytes()).toString();
        byHash.putIfAbsent(hash, () => []).add(f);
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
          CleanOutcome.needsPermission, 'Falta permiso de fotos/video.');
    }
    final assets = selected.map((f) => f.asset).toList();
    try {
      if (toTrash) {
        await PhotoManager.editor.android.moveToTrash(assets);
        return CleanResult(CleanOutcome.done,
            '${assets.length} archivo(s) movidos a la papelera.');
      }
      final deletedIds =
          await PhotoManager.editor.deleteWithIds(assets.map((a) => a.id).toList());
      return CleanResult(CleanOutcome.done,
          '${deletedIds.length} de ${assets.length} archivo(s) borrados.');
    } catch (e) {
      return CleanResult(CleanOutcome.error, 'Falló: $e');
    }
  }
}
