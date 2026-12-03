import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/cleanable_file.dart';
import '../services/file_cleaner_service.dart';

enum _Filter { old, duplicates, large }

/// Módulo 3 (ver ESPECIFICACION.md): limpiador de fotos/video. Filtra por
/// antiguos (+10 meses), duplicados o grandes; selección múltiple; borra
/// definitivo o a papelera.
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
  List<CleanableFile> _all = const [];
  List<CleanableFile> _shown = const [];
  _Filter _filter = _Filter.old;
  bool _toTrash = true;
  final Set<CleanableFile> _selected = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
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
    final all = await _service.loadAll();
    if (!mounted) return;
    setState(() {
      _hasPermission = true;
      _all = all;
      _loading = false;
    });
    await _applyFilter();
  }

  Future<void> _applyFilter() async {
    setState(() {
      _busy = true;
      _selected.clear();
    });
    final List<CleanableFile> result;
    switch (_filter) {
      case _Filter.old:
        result = _service.olderThan(_all);
      case _Filter.duplicates:
        result = await _service.duplicates(_all);
      case _Filter.large:
        result = _service.largerThan(_all);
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

  Future<void> _confirmAndDelete() async {
    if (_selected.isEmpty) return;
    final totalMb =
        _selected.fold<double>(0, (sum, f) => sum + f.sizeMb).toStringAsFixed(1);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar'),
        content: Text(_toTrash
            ? 'Mandar ${_selected.length} archivo(s) ($totalMb MB) a la papelera del sistema. Se pueden recuperar ahí por un tiempo. ¿Continuar?'
            : 'Borrar PERMANENTEMENTE ${_selected.length} archivo(s) ($totalMb MB). Esto no se puede deshacer. ¿Continuar?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmar')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    final result =
        await _service.delete(_selected.toList(), toTrash: _toTrash);
    if (mounted) setState(() => _busy = false);
    _toast(result.message);
    if (result.outcome == CleanOutcome.done) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Limpiador de archivos')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_hasPermission
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                            'Sin permiso de fotos/video no se puede escanear la galería.'),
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
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: SegmentedButton<_Filter>(
                        segments: const [
                          ButtonSegment(
                              value: _Filter.old, label: Text('Antiguos')),
                          ButtonSegment(
                              value: _Filter.duplicates,
                              label: Text('Duplicados')),
                          ButtonSegment(
                              value: _Filter.large, label: Text('Grandes')),
                        ],
                        selected: {_filter},
                        onSelectionChanged: (s) {
                          setState(() => _filter = s.first);
                          _applyFilter();
                        },
                      ),
                    ),
                    if (_busy) const LinearProgressIndicator(),
                    Expanded(
                      child: _shown.isEmpty
                          ? const Center(child: Text('Nada que mostrar aquí.'))
                          : ListView.builder(
                              itemCount: _shown.length,
                              itemBuilder: (context, i) {
                                final f = _shown[i];
                                final selected = _selected.contains(f);
                                return CheckboxListTile(
                                  value: selected,
                                  onChanged: _busy
                                      ? null
                                      : (_) => setState(() => selected
                                          ? _selected.remove(f)
                                          : _selected.add(f)),
                                  title: Text(
                                      '${f.sizeMb.toStringAsFixed(1)} MB'),
                                  subtitle: Text(
                                      '${f.date.toLocal()}'.split('.').first),
                                );
                              },
                            ),
                    ),
                    SwitchListTile(
                      value: _toTrash,
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _toTrash = v),
                      title: const Text('Dejar en papelera'),
                      subtitle: Text(_toTrash
                          ? 'Recuperable por un tiempo'
                          : 'Borrado definitivo, sin vuelta atrás'),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          icon: const Icon(Icons.delete_forever),
                          label: Text(_selected.isEmpty
                              ? 'Elegí archivos arriba'
                              : 'Eliminar ${_selected.length} seleccionado(s)'),
                          onPressed: _busy || _selected.isEmpty
                              ? null
                              : _confirmAndDelete,
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
