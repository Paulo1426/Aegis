import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/device.dart';
import '../providers/scan_provider.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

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

  @override
  Widget build(BuildContext context) {
    final devices = _provider.devices;
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text('Escaneo de red')),
        floatingActionButton: FloatingActionButton(
          onPressed: _provider.state == ScanState.scanning ? null : _startScan,
          tooltip: 'Escanear subred',
          child: _provider.state == ScanState.scanning
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.wifi_find),
        ),
        body: switch (_provider.state) {
          ScanState.idle => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Toca el botón para barrer la red WiFi a la que estás '
                'conectado.\n\nEn redes que no son tuyas (universidad, café) '
                'escanea solo con permiso: sus normas pueden prohibirlo. Muchas '
                'redes públicas aíslan los equipos y solo verás el router.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          ScanState.error => Center(
            child: Text(
              'Error: ${_provider.errorMessage}',
              style: const TextStyle(color: Colors.red),
            ),
          ),
          ScanState.scanning || ScanState.done =>
            devices.isEmpty
                ? const Center(child: Text('Ningún dispositivo respondió aún.'))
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
      ('Sistema estimado', device.osGuess.label),
      ('Tiempo de respuesta', '${device.rtt?.inMilliseconds ?? '?'} ms'),
      ('TTL', '${device.ttl ?? '?'}'),
      ('Visto', '${device.lastSeen}'.split('.').first),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            for (final (label, value) in rows)
              ListTile(
                dense: true,
                title: Text(label),
                subtitle: SelectableText(value),
              ),
          ],
        ),
      ),
    );
  }
}
