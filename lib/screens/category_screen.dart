import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/cleanable_file.dart';
import '../services/device_usage.dart';
import '../services/file_cleaner_service.dart';
import '../widgets/asset_thumbnail.dart';
import '../widgets/delete_button.dart';
import '../widgets/delete_dialog.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

/// Porciones de la torta que se pueden abrir. [label] es el de la leyenda.
enum StorageCategory {
  apps('Aplicaciones'),
  videos('Videos'),
  images('Fotos'),
  audio('Audio'),
  documents('Documentos'),
  compressed('Comprimidos'),
  others('Otros');

  const StorageCategory(this.label);
  final String label;
}

/// Una fila: una app, o un archivo que se puede marcar para borrar.
typedef _Item = ({
  String id,
  String name,
  String detail,
  int? size,
  Widget leading,
  AssetEntity? asset,
});

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.category, this.onDeleted});

  final StorageCategory category;
  final VoidCallback? onDeleted;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _service = FileCleanerService();
  final Set<String> _selected = {};
  late final AppLifecycleListener _lifecycle;

  List<_Item>? _items; // null mientras carga
  bool _needsAccess = false;
  String? _error;

  bool get _isApps => widget.category == StorageCategory.apps;

  @override
  void initState() {
    super.initState();
    // Al volver de Ajustes (permiso concedido o app desinstalada) se relee.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_isApps || _needsAccess) _load();
      },
    );
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = switch (widget.category) {
        StorageCategory.apps => await _apps(),
        StorageCategory.videos => await _media(AssetType.video),
        StorageCategory.images => await _media(AssetType.image),
        StorageCategory.audio => await _files(kind: 'audio'),
        StorageCategory.documents => await _files(kind: 'documents'),
        StorageCategory.compressed => await _files(kind: 'compressed'),
        StorageCategory.others => await _files(kind: 'others'),
      };
      if (!mounted) return;
      setState(() {
        _needsAccess = items == null;
        _items = items ?? const [];
        _selected.retainAll(_items!.map((i) => i.id));
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo leer: $e');
    }
  }

  /// Apps instaladas por el usuario, de mayor a menor.
  Future<List<_Item>> _apps() async {
    final apps = await InstalledApps.getInstalledApps(
      excludeSystemApps: true,
      withIcon: true,
    );
    final sizes = await loadAppSizes(apps.map((a) => a.packageName).toList());
    int sizeOf(AppInfo a) => sizes?[a.packageName] ?? 0;
    apps.sort((a, b) {
      final bySize = sizeOf(b) - sizeOf(a);
      return bySize != 0 ? bySize : a.name.compareTo(b.name);
    });
    return [
      for (final app in apps)
        (
          id: app.packageName,
          name: app.name,
          detail: '',
          size: sizes == null ? null : sizeOf(app),
          leading: app.icon == null
              ? const Icon(Icons.android, size: 40)
              : Image.memory(app.icon!, width: 40, height: 40),
          asset: null,
        ),
    ];
  }

  Future<List<_Item>> _media(AssetType type) async {
    final files =
        (await _service.loadAll()).where((f) => f.asset.type == type).toList()
          ..sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    return [
      for (final f in files)
        (
          id: f.asset.id,
          name: f.name,
          detail: _day(f.date),
          size: f.sizeBytes,
          leading: SizedBox.square(
            dimension: 56,
            child: AssetThumbnail(key: ValueKey(f.asset.id), asset: f.asset),
          ),
          asset: f.asset,
        ),
    ];
  }

  static const _icons = {
    'audio': Icons.audio_file,
    'documents': Icons.description,
    'compressed': Icons.folder_zip,
    'others': Icons.insert_drive_file,
  };

  Future<List<_Item>?> _files({required String kind}) async {
    final files = await loadSharedFiles(kind: kind);
    if (files == null) return null;
    return [
      for (final f in files)
        (
          id: '${f.id}',
          name: f.path.split('/').last,
          // La carpeta ayuda a saber de qué app salió antes de borrar.
          detail:
              '${_day(f.modified)} · '
              '${f.path.replaceFirst('/storage/emulated/0/', '').split('/').reversed.skip(1).toList().reversed.join('/')}',
          size: f.size,
          leading: Icon(_icons[kind], size: 40),
          asset: null,
        ),
    ];
  }

  static String _day(DateTime date) => '${date.toLocal()}'.split(' ').first;

  List<_Item> get _marked =>
      _items!.where((i) => _selected.contains(i.id)).toList();

  /// Pregunta cómo borrar y devuelve el borrado para el botón animado.
  Future<Work?> _confirmDelete() async {
    final marked = _marked;
    final toTrash = await askDeleteMode(
      context,
      count: marked.length,
      bytes: marked.fold(0, (sum, i) => sum + (i.size ?? 0)),
    );
    if (toTrash == null) return null;
    return () async {
      String message;
      var done = false;
      try {
        final result = marked.first.asset == null
            ? await deleteSharedFiles(
                marked.map((i) => int.parse(i.id)).toList(),
                toTrash: toTrash,
              )
            : await _service.delete([
                for (final i in marked)
                  CleanableFile(
                    asset: i.asset!,
                    sizeBytes: i.size!,
                    date: i.asset!.createDateTime,
                  ),
              ], toTrash: toTrash);
        message = result.message;
        done = result.outcome == CleanOutcome.done;
        if (done) widget.onDeleted?.call();
      } catch (e) {
        message = 'Falló: $e';
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
      return done;
    };
  }

  Widget _tile(_Item item) {
    final size = item.size == null ? '' : formatSize(item.size!);
    final title = Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis);
    return LiquidGlassCard(
      blur: 0,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: _isApps
          // Desinstalar y borrar datos se hace en la ficha de Android.
          ? ListTile(
              leading: item.leading,
              title: title,
              trailing: Text(size),
              onTap: () => InstalledApps.openSettings(item.id),
            )
          : CheckboxListTile(
              secondary: item.leading,
              title: title,
              subtitle: Text(
                '$size · ${item.detail}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              value: _selected.contains(item.id),
              onChanged: (checked) => setState(
                () => checked!
                    ? _selected.add(item.id)
                    : _selected.remove(item.id),
              ),
            ),
    );
  }

  Widget _message(String text, [String? button, VoidCallback? onPressed]) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text, textAlign: TextAlign.center),
              if (button != null) ...[
                const SizedBox(height: 12),
                FilledButton(onPressed: onPressed, child: Text(button)),
              ],
            ],
          ),
        ),
      );

  Widget _body() {
    if (_error != null) return _message(_error!);
    final items = _items;
    if (items == null) return const Center(child: CircularProgressIndicator());
    if (_needsAccess) {
      return _message(
        'Para ver estos archivos, Android pide "Acceso a todos los archivos". '
            'Aegis lo usa solo para listarlos y borrar los que marques.',
        'Permitir acceso',
        openFilesAccess,
      );
    }
    if (items.isEmpty) return _message('No hay archivos en esta categoría.');
    return Column(
      children: [
        if (_isApps && items.first.size == null)
          const TextButton(
            onPressed: openUsageAccess,
            child: Text('Permitir ver el tamaño de cada app'),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) => _tile(items[i]),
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
                prepare: _confirmDelete,
                onFinished: () {
                  if (!mounted) return;
                  setState(_selected.clear);
                  _load();
                },
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(title: Text(widget.category.label)),
        body: _body(),
      ),
    );
  }
}
