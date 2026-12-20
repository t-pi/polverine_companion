import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../bluetooth/polverine_protocol.dart';
import '../persistence/environmental_database.dart';
import '../polverine/polverine_reading.dart';

const backgroundDeviceIdKey = 'polverine_background_device_id';
const backgroundStatusKey = 'polverine_background_status';
const backgroundLastReceiveKey = 'polverine_background_last_receive';
const backgroundHeartbeatKey = 'polverine_background_heartbeat';

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onBackgroundStart(ServiceInstance serviceInstance) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  final preferences = await SharedPreferences.getInstance();
  final remoteId = preferences.getString(backgroundDeviceIdKey);
  if (remoteId == null || remoteId.isEmpty) {
    await preferences.setString(backgroundStatusKey, 'No device configured');
    await preferences.setString(
      backgroundHeartbeatKey,
      DateTime.now().toIso8601String(),
    );
    serviceInstance.stopSelf();
    return;
  }
  await preferences.setString(backgroundStatusKey, 'Starting');
  await preferences.setString(
    backgroundHeartbeatKey,
    DateTime.now().toIso8601String(),
  );

  final database = EnvironmentalDatabase();
  await database.open();

  Position? latestPosition;
  StreamSubscription<Position>? positionSubscription;
  StreamSubscription<List<int>>? characteristicSubscription;
  BluetoothDevice? device;

  if (await Geolocator.isLocationServiceEnabled()) {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always) {
      positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((position) => latestPosition = position);
    }
  }

  final parser = BleJsonStreamParser();
  Timer.periodic(const Duration(seconds: 30), (_) async {
    await preferences.setString(
      backgroundHeartbeatKey,
      DateTime.now().toIso8601String(),
    );
  });
  try {
    device = BluetoothDevice.fromId(remoteId);
    await device.connect(
      license: License.nonprofit,
      mtu: 512,
      timeout: const Duration(seconds: 35),
    );
    final services = await device.discoverServices();
    for (final bluetoothService in services) {
      if (!bluetoothUuidMatches(
        bluetoothService.uuid.toString(),
        bleServiceSerial,
      )) {
        continue;
      }
      for (final characteristic in bluetoothService.characteristics) {
        if (!bluetoothUuidMatches(
          characteristic.uuid.toString(),
          bleCharSerialNotify,
        )) {
          continue;
        }
        await characteristic.setNotifyValue(true);
        await preferences.setString(backgroundStatusKey, 'Connected');
        characteristicSubscription = characteristic.onValueReceived.listen((
          data,
        ) async {
          for (final reading in parser.add(data)) {
            final located = _withPosition(reading, latestPosition);
            await database.insert(located);
          }
          await preferences.setString(backgroundStatusKey, 'Receiving');
          await preferences.setString(
            backgroundLastReceiveKey,
            DateTime.now().toIso8601String(),
          );
          if (serviceInstance is AndroidServiceInstance) {
            await serviceInstance.setForegroundNotificationInfo(
              title: 'Polverine collection active',
              content:
                  'Receiving data • last ${DateTime.now().toLocal().toIso8601String().substring(11, 19)}',
            );
          }
        });
        if (serviceInstance is AndroidServiceInstance) {
          await serviceInstance.setAsForegroundService();
          await serviceInstance.setForegroundNotificationInfo(
            title: 'Polverine collection active',
            content: 'Connected to $remoteId',
          );
        }
        serviceInstance.on('stop').listen((_) async {
          await preferences.setString(backgroundStatusKey, 'Stopped');
          await characteristicSubscription?.cancel();
          await positionSubscription?.cancel();
          await database.close();
          await device?.disconnect(queue: false);
          serviceInstance.stopSelf();
        });
        return;
      }
    }
  } catch (error) {
    await preferences.setString(
      backgroundStatusKey,
      'Connection failed: ${error.toString()}',
    );
    await preferences.setString(
      backgroundHeartbeatKey,
      DateTime.now().toIso8601String(),
    );
    await positionSubscription?.cancel();
    await database.close();
    await device?.disconnect(queue: false);
    serviceInstance.stopSelf();
  }
}

PolverineReading _withPosition(PolverineReading reading, Position? position) {
  if (position == null) return reading;
  return reading.copyWith(
    latitude: position.latitude,
    longitude: position.longitude,
    locationTimestamp: position.timestamp,
  );
}
