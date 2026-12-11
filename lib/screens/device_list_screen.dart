import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/device.dart';
import '../providers/scan_provider.dart';
import '../theme/palais_theme.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';
import '../widgets/radar_pulse.dart';
import '../widgets/router_sheet.dart';

/// Pantalla del Módulo 1 (ver ESPECIFICACION.md). Barrido de la subred WiFi
/// actual: nombre, IP, RTT y SO estimado por TTL.
class DeviceListScreen extends StatefulWidget {
  const DeviceListScreen({super.key});

  @override
  State<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends State<DeviceListScreen> {
  final _provider = ScanProvider();

  @override
  void initState() {
    super.initState();
    _provider.addListener(_onProviderChange);
  }

  @override
  void dispose() {
    _provider.removeListener(_onProviderChange);
    super.dispose();
  }

  void _onProviderChange() => setState(() {});

  Future<void> _startScan() async {
    // network_info_plus necesita este permiso para leer datos de la WiFi
    // en Android 10+; sin él, ownIp() devuelve null y no hay nada que barrer.
    final status = await Permission.locationWhenInUse.request();
    if (!status.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sin permiso de ubicación no se puede leer la IP/subred WiFi.',
          ),
        ),
      );
      return;
    }
    _provider.startScan();
  }

  Future<void> _openRouterSheet() async {
    final gateway = await _provider.gatewayIp();
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => RouterSheet(gatewayIp: gateway),
    );
  }

  @override
  Widget build(BuildContext context) {
    final devices = _provider.devices;
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Escaneo de red'),
          actions: [
            IconButton(
              tooltip: 'Administrar router',
              icon: const Icon(Icons.router),
              onPressed: _openRouterSheet,
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _provider.state == ScanState.scanning ? null : _startScan,
          tooltip: 'Escanear subred',
          extendedPadding: const EdgeInsets.symmetric(
            horizontal: 32,
            vertical: 12,
          ),
          icon: _provider.state == ScanState.scanning
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.wifi_find, size: 26),
          label: Text(
            _provider.state == ScanState.scanning ? 'Escaneando…' : 'Escanear',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        body: switch (_provider.state) {
          ScanState.idle => const Center(
            child: RadarPulse(active: true, icon: Icons.wifi),
          ),
          // El único error posible aquí es no tener WiFi: no es una falla
          // real de la app, así que se ve como el resto de los estados
          // vacíos (ícono + texto), no como un error en rojo.
          ScanState.error => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadarPulse(
                  active: false,
                  icon: Icons.wifi_off,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    _provider.errorMessage ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              ],
            ),
          ),
          ScanState.scanning || ScanState.done =>
            devices.isEmpty
                ? Center(
                    child: RadarPulse(
                      active: _provider.state == ScanState.scanning,
                      icon: _provider.state == ScanState.scanning
                          ? Icons.wifi_find
                          : Icons.wifi_off,
                    ),
                  )
                : ListView.builder(
                    itemCount: devices.length,
                    itemBuilder: (context, i) => _DeviceTile(devices[i]),
                  ),
        },
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final Device device;
  const _DeviceTile(this.device);

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      blur: 0,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: const Icon(Icons.devices_other),
        title: Text(device.ip),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => _DeviceDetail(device),
        ),
      ),
    );
  }
}

class _DeviceDetail extends StatelessWidget {
  final Device device;
  const _DeviceDetail(this.device);

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Nombre', device.name ?? 'El equipo no publica ninguno'),
      ('IP', device.ip),
      ('MAC y fabricante', 'No disponibles: Android 10+ no deja leerlos'),
      ('Tiempo de respuesta', '${device.rtt?.inMilliseconds ?? '?'} ms'),
      ('TTL', '${device.ttl ?? '?'}'),
      ('Visto', '${device.lastSeen}'.split('.').first),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
          child: LiquidGlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (label, value) in rows)
                  ListTile(
                    dense: true,
                    title: Text(label),
                    // "Visto" es una fecha: metadato, con el tipo y color de
                    // metadato de la paleta (solo el tema oscuro define uno
                    // propio; en el claro basta con el texto secundario).
                    subtitle: label == 'Visto'
                        ? Builder(
                            builder: (context) {
                              final oscuro =
                                  Theme.of(context).brightness ==
                                  Brightness.dark;
                              return SelectableText(
                                value,
                                style: TextStyle(
                                  fontFamily: oscuro
                                      ? PalaisTheme.metaFont
                                      : null,
                                  color: oscuro
                                      ? PalaisTheme.gold
                                      : PalaisTheme.mutedGray,
                                ),
                              );
                            },
                          )
                        : SelectableText(value),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
