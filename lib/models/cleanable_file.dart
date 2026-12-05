import 'package:photo_manager/photo_manager.dart';

/// Razón por la que un archivo aparece en el limpiador. Un mismo archivo
/// puede calificar por más de una (ej. viejo Y grande); se guarda solo la
/// razón con la que se lo encontró en el filtro activo.
enum CleanReason { old, duplicate, large }

/// Foto/video candidato a limpieza, con su tamaño ya resuelto (fileSize de
/// AssetEntity es async, se resuelve una vez al cargar para no repetir el
/// canal de plataforma en cada filtro/orden).
class CleanableFile {
  final AssetEntity asset;
  final int sizeBytes;
  final DateTime date;

  const CleanableFile({
    required this.asset,
    required this.sizeBytes,
    required this.date,
  });

  String get name {
    final title = asset.title;
    return title == null || title.isEmpty ? 'Sin nombre' : title;
  }

  double get sizeMb => sizeBytes / (1024 * 1024);
}
