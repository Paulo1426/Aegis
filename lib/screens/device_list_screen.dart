import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/device.dart';
import '../providers/scan_provider.dart';

/// Pantalla del Módulo 1 (ver ESPECIFICACION.md). Barrido de la subred WiFi
/// propia: IP, si respondió, RTT y SO estimado por TTL. MAC/vendor/hostname
/// quedan pendientes (ver nota en models/device.dart).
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Sin permiso de ubicación no se puede leer la IP/subred WiFi.'),
      ));
      return;
    }
    _provider.startScan();
  }

  @override
  Widget build(BuildContext context) {
    final devices = _provider.devices;
    return Scaffold(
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
            child: Text('Toca el botón para barrer tu red WiFi actual.')),
        ScanState.error => Center(
            child: Text('Error: ${_provider.errorMessage}',
                style: const TextStyle(color: Colors.red))),
        ScanState.scanning || ScanState.done => devices.isEmpty
            ? const Center(child: Text('Ningún dispositivo respondió aún.'))
            : ListView.builder(
                itemCount: devices.length,
                itemBuilder: (context, i) => _DeviceTile(devices[i]),
              ),
      },
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final Device device;
  const _DeviceTile(this.device);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.devices_other),
      title: Text(device.ip),
      subtitle: Text(
        'RTT: ${device.rtt?.inMilliseconds ?? '?'} ms · TTL: ${device.ttl ?? '?'} · ${device.osGuess.label}',
      ),
    );
  }
}
