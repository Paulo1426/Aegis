import 'package:flutter/foundation.dart';

import '../models/device.dart';
import '../services/network_scanner.dart';

enum ScanState { idle, scanning, done, error }

/// Estado del barrido para la UI. ChangeNotifier simple, sin paquete de
/// state management: el proyecto no trae provider/riverpod y no hace falta
/// para una lista que solo crece durante el escaneo.
class ScanProvider extends ChangeNotifier {
  final NetworkScanner _scanner = NetworkScanner();

  ScanState state = ScanState.idle;
  final List<Device> devices = [];
  String? errorMessage;

  Future<String?> gatewayIp() => _scanner.gatewayIp();

  Future<void> startScan() async {
    state = ScanState.scanning;
    devices.clear();
    errorMessage = null;
    notifyListeners();
    try {
      await for (final device in _scanner.scan()) {
        devices.add(device);
        notifyListeners();
      }
      state = ScanState.done;
    } catch (e) {
      state = ScanState.error;
      errorMessage = '$e';
    }
    notifyListeners();
  }
}
