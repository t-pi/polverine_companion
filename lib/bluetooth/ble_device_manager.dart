import 'dart:async';

import 'package:async/async.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../polverine/polverine_reading.dart';
import 'polverine_protocol.dart';

class BleDeviceManager {
  BleDeviceManager({
    required this.myBleDevice,
    required this.advertisedName,
    required this.onReading,
    required this.onError,
  });

  final BluetoothDevice myBleDevice;
  final String advertisedName;
  final void Function(PolverineReading) onReading;
  final void Function(Object, StackTrace) onError;

  RestartableTimer? _watchdogTimer;
  BluetoothCharacteristic? _serialCharacteristic;
  StreamSubscription<List<int>>? _subscription;
  StreamSubscription<BluetoothConnectionState>? _bleStateSubscription;
  final BleJsonStreamParser _parser = BleJsonStreamParser();

  String bleName = '';
  BluetoothConnectionState deviceConnected =
      BluetoothConnectionState.disconnected;
  bool notificationStatus = false;

  void startWatchdogForNotify({int minutes = 2}) {
    final timeout = Duration(minutes: minutes > 1 ? minutes : 1);
    _watchdogTimer?.cancel();
    _watchdogTimer = RestartableTimer(timeout, () async {
      await setNotifications(true);
      _watchdogTimer?.reset();
    });
  }

  void stopWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
  }

  Future<void> startDevice(
    void Function(BluetoothConnectionState) onBleStateChange,
  ) async {
    _bleStateSubscription = myBleDevice.connectionState.listen((state) {
      deviceConnected = state;
      onBleStateChange(state);
    });
    await myBleDevice.connect(license: License.nonprofit, mtu: 512);

    bleName = advertisedName.isNotEmpty
        ? advertisedName
        : myBleDevice.platformName.isNotEmpty
        ? myBleDevice.platformName
        : 'POLVERINE';
    final services = await myBleDevice.discoverServices();
    for (final service in services) {
      if (!bluetoothUuidMatches(service.uuid.toString(), bleServiceSerial)) {
        continue;
      }
      for (final characteristic in service.characteristics) {
        if (!bluetoothUuidMatches(
          characteristic.uuid.toString(),
          bleCharSerialNotify,
        )) {
          continue;
        }
        _serialCharacteristic = characteristic;
        notificationStatus = true;
        await characteristic.setNotifyValue(true);
        _subscription = characteristic.lastValueStream.listen((data) {
          _watchdogTimer?.reset();
          try {
            for (final reading in _parser.add(data)) {
              onReading(reading);
            }
          } catch (error, stackTrace) {
            onError(error, stackTrace);
          }
        });
        startWatchdogForNotify();
        return;
      }
    }
    throw StateError(
      'The connected device does not expose the Polverine serial characteristic.',
    );
  }

  Future<void> setNotifications(bool enabled) async {
    final characteristic = _serialCharacteristic;
    if (deviceConnected != BluetoothConnectionState.connected ||
        characteristic == null) {
      return;
    }

    notificationStatus = enabled;
    await _subscription?.cancel();
    _subscription = null;
    await characteristic.setNotifyValue(enabled);
    if (enabled) {
      _subscription = characteristic.lastValueStream.listen((data) {
        try {
          for (final reading in _parser.add(data)) {
            onReading(reading);
          }
        } catch (error, stackTrace) {
          onError(error, stackTrace);
        }
      });
      startWatchdogForNotify();
    } else {
      stopWatchdog();
    }
  }

  Future<void> stopDevice() async {
    stopWatchdog();
    await _subscription?.cancel();
    _subscription = null;
    if (deviceConnected == BluetoothConnectionState.connected) {
      final characteristic = _serialCharacteristic;
      if (notificationStatus && characteristic != null) {
        await characteristic.setNotifyValue(false);
      }
    }
    await myBleDevice.disconnect(queue: false);
    await _bleStateSubscription?.cancel();
    _bleStateSubscription = null;
    notificationStatus = false;
    _serialCharacteristic = null;
  }
}
