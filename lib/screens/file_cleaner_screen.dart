import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/cleanable_file.dart';
import '../services/device_usage.dart';
import '../services/file_cleaner_service.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/storage_chart.dart';
import 'category_screen.dart';
import 'filtered_files_screen.dart';

/// Módulo 3 (ver ESPECIFICACION.md): gráfico del almacenamiento y accesos a
/// "Grandes"/"Duplicados" (que abren en su propia ventana, en
/// filtered_files_screen.dart).
class FileCleanerScreen extends StatefulWidget {
  const FileCleanerScreen({super.key});

  @override
  State<FileCleanerScreen> createState() => _FileCleanerScreenState();
}

class _FileCleanerScreenState extends State<FileCleanerScreen> {
  final _service = FileCleanerService();

  bool _loading = true;
  bool _hasPermission = false;
  String _progress = '';
  List<CleanableFile> _all = const [];
  ({int total, int free, Map<String, int>? breakdown})? _storage;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Al volver de Ajustes con el permiso, solo se relee el almacenamiento.
    _lifecycle = AppLifecycleListener(onResume: _loadStorage);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _loadStorage() async {
    try {
      final storage = await loadStorage();
      if (mounted) setState(() => _storage = storage);
    } catch (e) {
      _toast('No se pudo leer el almacenamiento: $e');
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _loadStorage();
    final granted = await _service.hasPermission();
    if (!granted) {
      final state = await _service.requestPermission();
      if (!mounted) return;
      if (!state.isAuth && !state.hasAccess) {
        setState(() {
          _hasPermission = false;
          _loading = false;
        });
        return;
      }
    }
    var all = <CleanableFile>[];
    try {
      all = await _service.loadAll(
        onProgress: (done, total) {
          if (mounted) setState(() => _progress = '$done de $total');
        },
      );
    } catch (e) {
      _toast('No se pudo leer la galería: $e');
    }
    if (!mounted) return;
    setState(() {
      _hasPermission = true;
      _all = all;
      _loading = false;
    });
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  int _bytesOf(Iterable<CleanableFile> files) =>
      files.fold(0, (sum, f) => sum + f.sizeBytes);

  /// Abre "Grandes" o "Duplicados" en su propia ventana; si se borró algo,
  /// relee el almacenamiento.
  Future<void> _openFilter(FileFilter filter) async {
    var changed = false;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FilteredFilesScreen(
          filter: filter,
          all: _all,
          onDeleted: () => changed = true,
        ),
      ),
    );
    if (changed && mounted) await _load();
  }

  /// Abre los archivos de una porción de la torta; si se borró algo, relee.
  Future<void> _openCategory(StorageCategory category) async {
    var changed = false;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CategoryScreen(category: category, onDeleted: () => changed = true),
      ),
    );
    if (changed && mounted) await _load();
  }

  /// Torta del almacenamiento y accesos a "Grandes"/"Duplicados" (cada uno
  /// abre su propia ventana con los resultados).
  Widget _body() {
    final storage = _storage;
    return Column(
      children: [
        if (storage != null) ...[
          StorageChart(
            total: storage.total,
            actions: {
              for (final category in StorageCategory.values)
                category.label: () => _openCategory(category),
              // Sin "Acceso a todos los archivos" la torta junta documentos,
              // comprimidos y otros en una sola porción.
              'Documentos y otros': () =>
                  _openCategory(StorageCategory.documents),
            },
            slices: storageSlices(
              total: storage.total,
              free: storage.free,
              breakdown: storage.breakdown,
              galleryImages: _bytesOf(
                _all.where((f) => f.asset.type == AssetType.image),
              ),
              galleryVideos: _bytesOf(
                _all.where((f) => f.asset.type == AssetType.video),
              ),
            ),
          ),
          if (storage.breakdown == null)
            const TextButton(
              onPressed: openUsageAccess,
              child: Text('Permitir ver el detalle completo'),
            ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openFilter(FileFilter.large),
                  child: const Text('Grandes'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openFilter(FileFilter.duplicates),
                  child: const Text('Duplicados'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text('Limpiador de archivos')),
        body: _loading
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text('Leyendo galería… $_progress'),
                  ],
                ),
              )
            : !_hasPermission
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Sin permiso de fotos/video no se puede escanear la galería.',
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => PhotoManager.openSetting(),
                        child: const Text('Abrir ajustes'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(child: _body()),
      ),
    );
  }
}
