import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/cleanable_file.dart';
import '../services/device_usage.dart';
import '../services/file_cleaner_service.dart';
import '../widgets/asset_thumbnail.dart';
import '../widgets/delete_button.dart';
import '../widgets/delete_dialog.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';
import '../widgets/storage_chart.dart';
import 'category_screen.dart';

enum _Filter { duplicates, large }

/// Módulo 3 (ver ESPECIFICACION.md): gráfico del almacenamiento y limpiador de
/// fotos/video duplicados o grandes; selección múltiple; al borrar se elige
/// papelera o definitivo.
class FileCleanerScreen extends StatefulWidget {
  const FileCleanerScreen({super.key});

  @override
  State<FileCleanerScreen> createState() => _FileCleanerScreenState();
}

class _FileCleanerScreenState extends State<FileCleanerScreen> {
  final _service = FileCleanerService();

  bool _loading = true;
  bool _busy = false;
  bool _hasPermission = false;
  String _progress = '';
  List<CleanableFile> _all = const [];
  List<CleanableFile> _shown = const [];
  // null: nada buscado todavía, el usuario debe elegir "Grandes" o
  // "Duplicados". Se mantiene entre recargas para no pedir elegir de nuevo.
  _Filter? _filter;
  ({int total, int free, Map<String, int>? breakdown})? _storage;
  final Set<CleanableFile> _selected = {};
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
    if (_filter != null) await _applyFilter();
  }

  Future<void> _applyFilter() async {
    final filter = _filter;
    if (filter == null) return;
    setState(() {
      _busy = true;
      _selected.clear();
    });
    var result = <CleanableFile>[];
    try {
      result = switch (filter) {
        _Filter.duplicates => await _service.duplicates(_all),
        _Filter.large => _service.largerThan(_all),
      };
    } catch (e) {
      _toast('No se pudo filtrar: $e');
    }
    if (!mounted) return;
    setState(() {
      _shown = result;
      _busy = false;
    });
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _preview(CleanableFile f) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(f.name),
        content: SizedBox(
          width: 400,
          height: 360,
          child: AssetThumbnail(
            asset: f.asset,
            pixels: 1080,
            fit: BoxFit.contain,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  int _bytesOf(Iterable<CleanableFile> files) =>
      files.fold(0, (sum, f) => sum + f.sizeBytes);

  /// Pregunta cómo borrar y devuelve el borrado para el botón animado.
  Future<Work?> _confirmDelete() async {
    if (_selected.isEmpty) return null;
    final marked = _selected.toList();
    final toTrash = await askDeleteMode(
      context,
      count: marked.length,
      bytes: _bytesOf(marked),
    );
    if (toTrash == null) return null;
    return () async {
      final result = await _service.delete(marked, toTrash: toTrash);
      _toast(result.message);
      return result.outcome == CleanOutcome.done;
    };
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

  /// Torta del almacenamiento y selector de filtro; sube con la lista.
  Widget _header() {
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
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<_Filter>(
            segments: const [
              ButtonSegment(value: _Filter.large, label: Text('Grandes')),
              ButtonSegment(
                value: _Filter.duplicates,
                label: Text('Duplicados'),
              ),
            ],
            selected: _filter == null ? const {} : {_filter!},
            emptySelectionAllowed: true,
            // Bloqueado mientras filtra: un resultado viejo no debe pisar al
            // filtro elegido después. Un toque que solo deselecciona se
            // ignora: no hay nada que "vaciar", hay que elegir el otro.
            onSelectionChanged: _busy
                ? null
                : (s) {
                    if (s.isEmpty) return;
                    setState(() => _filter = s.first);
                    _applyFilter();
                  },
          ),
        ),
        if (_busy) const LinearProgressIndicator(),
        if (_filter == null && !_busy)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Elige "Grandes" o "Duplicados" para buscar.'),
          )
        else if (_shown.isEmpty && !_busy)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Nada que mostrar aquí.'),
          ),
      ],
    );
  }

  Widget _tile(CleanableFile f) {
    final selected = _selected.contains(f);
    return LiquidGlassCard(
      blur: 0,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: CheckboxListTile(
        value: selected,
        onChanged: _busy
            ? null
            : (_) => setState(
                () => selected ? _selected.remove(f) : _selected.add(f),
              ),
        secondary: Tooltip(
          message: 'Ver vista previa',
          child: InkWell(
            onTap: () => _preview(f),
            child: SizedBox.square(
              dimension: 56,
              child: AssetThumbnail(key: ValueKey(f.asset.id), asset: f.asset),
            ),
          ),
        ),
        title: Text(f.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${formatSize(f.sizeBytes)} · '
          '${'${f.date.toLocal()}'.split(' ').first}',
        ),
      ),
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
            : Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      itemCount: _shown.length + 1,
                      itemBuilder: (context, i) =>
                          i == 0 ? _header() : _tile(_shown[i - 1]),
                    ),
                  ),
                  if (_selected.isNotEmpty)
                    SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: DeleteButton(
                          label: 'Borrar ${_selected.length} seleccionado(s)',
                          color: Theme.of(context).colorScheme.primary,
                          prepare: _busy ? null : _confirmDelete,
                          onFinished: () {
                            if (mounted) _load();
                          },
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
