import 'dart:async';
import 'dart:convert';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../bluetooth/ble_device_manager.dart';
import '../bluetooth/find_ble_devices_screen.dart';
import '../bluetooth/polverine_device.dart';
import '../background/polverine_background.dart';
import '../export/geojson_exporter.dart';
import '../location/location_manager.dart';
import '../measurement/environmental_colors.dart';
import '../persistence/environmental_database.dart';
import '../polverine/polverine_reading.dart';
import '../polverine/polverine_session.dart';

class PolverineBrain {
  PolverineBrain() {
    PackageInfo.fromPlatform().then((info) => packageInfo = info);
    locationManager = LocationManager(
      onPosUpdate: _onPosUpdate,
      onError: _onLocationError,
    );
    locationManager.startLocationManager().then((_) {
      geolocationGranted = locationManager.hasLocationPermission;
    });
  }

  PackageInfo? packageInfo;
  late final LocationManager locationManager;
  BleDeviceManager? bleDeviceManager;
  final PolverineDeviceModel polverineDevice = PolverineDeviceModel();
  final PolverineSession measurementSession = PolverineSession();
  final EnvironmentalDatabase database = EnvironmentalDatabase();
  final GeoJsonExporter _geoJsonExporter = GeoJsonExporter();

  final StreamController<LatLng> latLngStream =
      StreamController<LatLng>.broadcast();
  final StreamController<List<Marker>> markerStream =
      StreamController<List<Marker>>.broadcast();
  final StreamController<BluetoothConnectionState> bleStateStream =
      StreamController<BluetoothConnectionState>.broadcast();
  final StreamController<PolverineDeviceModel> deviceStream =
      StreamController<PolverineDeviceModel>.broadcast();
  final StreamController<PolverineSession> readingStream =
      StreamController<PolverineSession>.broadcast();
  final StreamController<String> errorStream =
      StreamController<String>.broadcast();

  bool geolocationGranted = false;
  bool databaseReady = false;
  final List<Marker> mapMarkers = <Marker>[];
  int markerCount = 0;

  Future<void> initialize() async {
    try {
      await database.open();
      final storedReadings = await database.loadLatest();
      for (final reading in storedReadings) {
        measurementSession.record(reading);
      }
      databaseReady = true;
      readingStream.add(measurementSession);
    } on DatabaseException catch (error) {
      errorStream.add('Could not open the local database: $error');
    }
  }

  String serializeMarkers() => _geoJsonExporter.serialize();

  void _addReadingMarker(PolverineReading reading) {
    markerCount++;
    final position = locationManager.myLatLng;
    final color = _readingColor(reading);
    mapMarkers.add(
      Marker(
        point: position,
        child: Icon(Icons.stop, color: color, size: 15.0),
      ),
    );
    _geoJsonExporter.addPoint(
      name: '${markerCount}_${reading.topic}_${reading.sensorId}',
      colorArgb: color.toARGB32(),
      properties: reading.toMap(),
      longitude: position.longitude,
      latitude: position.latitude,
    );
    markerStream.add(List<Marker>.unmodifiable(mapMarkers));
  }

  Color _readingColor(PolverineReading reading) {
    final pm25 = reading.pm25;
    if (pm25 != null) return pm25Color(pm25);
    final iaq = reading.iaq;
    if (iaq != null) return iaqColor(iaq);
    return Colors.grey;
  }

  void _onPosUpdate(Position newPosition) {
    final newLatLng = LatLng(newPosition.latitude, newPosition.longitude);
    mapMarkers.removeWhere(
      (marker) => marker.key == const ValueKey('location'),
    );
    mapMarkers.add(
      Marker(
        key: const ValueKey('location'),
        point: newLatLng,
        child: const Icon(Icons.location_on, color: Colors.teal, size: 30.0),
      ),
    );
    markerStream.add(List<Marker>.unmodifiable(mapMarkers));

    final latest =
        measurementSession.latestParticleReading ??
        measurementSession.latestEnvironmentalReading;
    if (latest != null) _addReadingMarker(latest);
    latLngStream.add(newLatLng);
  }

  void _onLocationError(Object error) {
    errorStream.add('Could not resolve the location address: $error');
  }

  void _onReadingData(PolverineReading reading) {
    final position = locationManager.myPos;
    final locatedReading = position == null
        ? reading
        : reading.copyWith(
            latitude: position.latitude,
            longitude: position.longitude,
            locationTimestamp: position.timestamp,
          );
    measurementSession.record(locatedReading);
    readingStream.add(measurementSession);
    if (databaseReady) {
      unawaited(_persistReading(locatedReading));
    }
  }

  Future<void> _persistReading(PolverineReading reading) async {
    try {
      await database.insert(reading);
    } on DatabaseException catch (error) {
      errorStream.add('Could not save the Polverine reading: $error');
    }
  }

  Future<void> exportFullDatabaseJson() async {
    try {
      final json = await database.exportFullDatabaseJson();
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(json),
              mimeType: 'application/json',
              name: 'polverine_database.json',
            ),
          ],
          text: 'Polverine full database export',
        ),
      );
    } on DatabaseException catch (error) {
      errorStream.add('Could not export the database: $error');
    } on StateError catch (error) {
      errorStream.add('Could not export the database: $error');
    } on PlatformException catch (error) {
      errorStream.add('Could not share the database export: $error');
    } on FormatException catch (error) {
      errorStream.add('Could not create the database export: $error');
    }
  }

  Future<void> startBackgroundCollection(String remoteId) async {
    await Permission.notification.request();
    await Permission.location.request();
    await Permission.locationAlways.request();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(backgroundDeviceIdKey, remoteId);
    await FlutterBackgroundService().startService();
  }

  Future<void> stopBackgroundCollection() async {
    final service = FlutterBackgroundService();
    service.invoke('stop');
  }

  Future<bool> isBackgroundCollectionRunning() =>
      FlutterBackgroundService().isRunning();

  Future<Map<String, String?>> backgroundCollectionStatus() async {
    final preferences = await SharedPreferences.getInstance();
    return <String, String?>{
      'status': preferences.getString(backgroundStatusKey),
      'lastReceive': preferences.getString(backgroundLastReceiveKey),
      'heartbeat': preferences.getString(backgroundHeartbeatKey),
    };
  }

  void _onBleError(Object error, StackTrace _) {
    errorStream.add('Could not parse Polverine BLE data: $error');
  }

  Future<void> connectBleDevice(BleDeviceSelection selection) async {
    await disconnectBleDevice();
    final manager = BleDeviceManager(
      myBleDevice: selection.device,
      advertisedName: selection.advertisedName,
      onReading: _onReadingData,
      onError: _onBleError,
    );
    bleDeviceManager = manager;
    await manager.startDevice(bleStateStream.add);
    polverineDevice.id = manager.bleName;
    deviceStream.add(polverineDevice);
  }

  Future<void> reconnectBleDevice() async {
    final manager = bleDeviceManager;
    if (manager == null) return;

    await manager.stopDevice();
    await manager.startDevice(bleStateStream.add);
    polverineDevice.id = manager.bleName;
    deviceStream.add(polverineDevice);
  }

  Future<void> disconnectBleDevice() async {
    final manager = bleDeviceManager;
    if (manager == null) return;

    await manager.stopDevice();
    bleDeviceManager = null;
    bleStateStream.add(BluetoothConnectionState.disconnected);
    polverineDevice.resetDevice();
    deviceStream.add(polverineDevice);
    measurementSession.clear();
    readingStream.add(measurementSession);
    mapMarkers.clear();
    _geoJsonExporter.clear();
    markerStream.add(const []);
  }

  Future<void> dispose() async {
    await locationManager.stopLocationManager();
    try {
      await disconnectBleDevice();
    } finally {
      await database.close();
      await Future.wait([
        latLngStream.close(),
        bleStateStream.close(),
        deviceStream.close(),
        readingStream.close(),
        markerStream.close(),
        errorStream.close(),
      ]);
    }
  }
}
