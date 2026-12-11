import 'package:flutter/material.dart';

import '../models/cleanable_file.dart';
import '../services/device_usage.dart';
import '../services/file_cleaner_service.dart';
import '../widgets/asset_thumbnail.dart';
import '../widgets/delete_button.dart';
import '../widgets/delete_dialog.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

enum FileFilter { duplicates, large }

extension FileFilterLabel on FileFilter {
  String get label => switch (this) {
    FileFilter.duplicates => 'Duplicados',
    FileFilter.large => 'Grandes',
  };
}

/// Resultado de "Grandes" o "Duplicados": ventana propia (antes aparecía
/// debajo de esos mismos botones, en el limpiador de archivos).
class FilteredFilesScreen extends StatefulWidget {
  const FilteredFilesScreen({
    super.key,
    required this.filter,
    required this.all,
    this.onDeleted,
  });

  final FileFilter filter;
  final List<CleanableFile> all;
  final VoidCallback? onDeleted;

  @override
  State<FilteredFilesScreen> createState() => _FilteredFilesScreenState();
}

class _FilteredFilesScreenState extends State<FilteredFilesScreen> {
  final _service = FileCleanerService();
  bool _loading = true;
  List<CleanableFile> _shown = const [];
  final Set<CleanableFile> _selected = {};
  List<CleanableFile> _lastMarked = const [];

  @override
  void initState() {
    super.initState();
    _applyFilter();
  }

  Future<void> _applyFilter() async {
    setState(() => _loading = true);
    var result = <CleanableFile>[];
    try {
      result = switch (widget.filter) {
        FileFilter.duplicates => await _service.duplicates(widget.all),
        FileFilter.large => _service.largerThan(widget.all),
      };
    } catch (e) {
      _toast('No se pudo filtrar: $e');
    }
    if (!mounted) return;
    setState(() {
      _shown = result;
      _loading = false;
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
    _lastMarked = marked;
    return () async {
      final result = await _service.delete(marked, toTrash: toTrash);
      _toast(result.message);
      return result.outcome == CleanOutcome.done;
    };
  }

  Widget _tile(CleanableFile f) {
    final selected = _selected.contains(f);
    return LiquidGlassCard(
      blur: 0,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: CheckboxListTile(
        value: selected,
        onChanged: (_) =>
            setState(() => selected ? _selected.remove(f) : _selected.add(f)),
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
        appBar: AppBar(title: Text(widget.filter.label)),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: _shown.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('Nada que mostrar aquí.'),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _shown.length,
                            itemBuilder: (context, i) => _tile(_shown[i]),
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
                            setState(() {
                              _shown = _shown
                                  .where((f) => !_lastMarked.contains(f))
                                  .toList();
                              _selected.clear();
                            });
                            widget.onDeleted?.call();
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
