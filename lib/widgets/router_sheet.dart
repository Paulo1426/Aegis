import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/router_brand.dart';

/// Hoja inferior para administrar el router: abre su panel web (donde sí se
/// ven los equipos con su MAC y su nombre) y sugiere usuario/contraseña de
/// fábrica según la marca; editables por si no coinciden.
class RouterSheet extends StatefulWidget {
  const RouterSheet({super.key, this.gatewayIp});

  final String? gatewayIp;

  @override
  State<RouterSheet> createState() => _RouterSheetState();
}

class _RouterSheetState extends State<RouterSheet> {
  RouterBrand? _brand;
  late final _ip = TextEditingController(text: widget.gatewayIp ?? '');
  final _user = TextEditingController();
  final _pass = TextEditingController();

  @override
  void initState() {
    super.initState();
    final sugeridas = suggestRouterBrands(widget.gatewayIp);
    if (sugeridas.isNotEmpty) _applyBrand(sugeridas.first);
  }

  @override
  void dispose() {
    _ip.dispose();
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _applyBrand(RouterBrand? brand) {
    setState(() => _brand = brand);
    if (brand == null) return;
    _user.text = brand.user;
    _pass.text = brand.password;
    if (_ip.text.isEmpty) _ip.text = brand.gatewayIps.first;
  }

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label copiado')));
  }

  Future<void> _open() async {
    final ip = _ip.text.trim();
    if (ip.isEmpty) return;
    final ok = await launchUrl(
      Uri.parse('http://$ip'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el panel del router.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Administrar router',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              const Text(
                'Abre el panel de tu router en el navegador: ahí se ven '
                'todos los equipos conectados, con su MAC y su nombre.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _ip,
                decoration: const InputDecoration(labelText: 'IP del router'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<RouterBrand?>(
                initialValue: _brand,
                decoration: const InputDecoration(
                  labelText: 'Marca (claves de fábrica)',
                ),
                items: [
                  const DropdownMenuItem(child: Text('Otra / escribir a mano')),
                  for (final b in routerBrands)
                    DropdownMenuItem(value: b, child: Text(b.name)),
                ],
                onChanged: _applyBrand,
              ),
              const SizedBox(height: 12),
              _credRow('Usuario', _user),
              const SizedBox(height: 8),
              _credRow('Contraseña', _pass),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.open_in_browser),
                  label: const Text('Abrir panel del router'),
                  onPressed: _open,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _credRow(String label, TextEditingController c) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: c,
          decoration: InputDecoration(labelText: label),
        ),
      ),
      IconButton(
        tooltip: 'Copiar $label',
        icon: const Icon(Icons.copy),
        onPressed: () => _copy(label, c.text),
      ),
    ],
  );
}
