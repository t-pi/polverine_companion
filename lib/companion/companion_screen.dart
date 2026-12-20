import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:polverine_companion/bluetooth/find_ble_devices_screen.dart';
import 'package:polverine_companion/bluetooth/polverine_device.dart';
import 'package:polverine_companion/companion/companion_controller.dart';
import 'package:polverine_companion/map/map_config.dart';
import 'package:polverine_companion/map/map_widget.dart';
import 'package:polverine_companion/measurement/environmental_chart.dart';
import 'package:polverine_companion/measurement/environmental_colors.dart';
import 'package:polverine_companion/polverine/polverine_session.dart';

class CompanionScreen extends StatefulWidget {
  const CompanionScreen({super.key});

  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen> {
  final PolverineBrain brain = PolverineBrain();
  late final MapWidget mapWidget;
  StreamSubscription<String>? _errorSubscription;

  @override
  void initState() {
    super.initState();
    mapWidget = MapWidget(brain);
    unawaited(brain.initialize());
    _errorSubscription = brain.errorStream.stream.listen((message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    });
  }

  @override
  void dispose() {
    unawaited(_errorSubscription?.cancel());
    unawaited(brain.dispose());
    super.dispose();
  }

  Future<void> _findBleDevice() async {
    final selection = await Navigator.of(context).push<BleDeviceSelection>(
      MaterialPageRoute(builder: (_) => const FindBleDevicesScreen()),
    );
    if (selection != null) {
      await brain.connectBleDevice(selection);
      if (!mounted) return;
      final collectInBackground = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Collect in background?'),
          content: const Text(
            'Keep Polverine collection running while this app is minimized?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Start'),
            ),
          ],
        ),
      );
      if (collectInBackground == true) {
        await brain.startBackgroundCollection(
          selection.device.remoteId.toString(),
        );
      }
    }
  }

  PreferredSizeWidget _appBar() {
    return AppBar(
      title: StreamBuilder<PolverineDeviceModel>(
        stream: brain.deviceStream.stream,
        builder: (_, snapshot) =>
            Text(snapshot.data?.name ?? 'Polverine Companion'),
      ),
      actions: [
        StreamBuilder<BluetoothConnectionState>(
          stream: brain.bleStateStream.stream,
          initialData: BluetoothConnectionState.disconnected,
          builder: (_, snapshot) {
            final state = snapshot.data;
            if (state == BluetoothConnectionState.connected) {
              return IconButton(
                onPressed: brain.reconnectBleDevice,
                icon: const Icon(Icons.bluetooth_connected),
              );
            }
            if (brain.bleDeviceManager == null) {
              return IconButton(
                onPressed: _findBleDevice,
                icon: const Icon(Icons.bluetooth_disabled),
              );
            }
            return IconButton(
              onPressed: brain.reconnectBleDevice,
              icon: const Icon(Icons.settings_bluetooth),
            );
          },
        ),
      ],
    );
  }

  Widget _drawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.teal),
            child: Text(
              'Polverine Sensors',
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.bluetooth_searching),
            title: const Text('Search for devices'),
            onTap: () async {
              await brain.disconnectBleDevice();
              if (!mounted) return;
              Navigator.pop(context);
              await _findBleDevice();
            },
          ),
          ListTile(
            leading: const Icon(Icons.bluetooth_disabled),
            title: const Text('Disconnect device'),
            onTap: () async {
              await brain.disconnectBleDevice();
              if (mounted) Navigator.pop(context);
            },
          ),
          StatefulBuilder(
            builder: (context, setDrawerState) {
              return FutureBuilder<Map<String, Object>>(
                future: () async {
                  final running = await brain.isBackgroundCollectionRunning();
                  final status = await brain.backgroundCollectionStatus();
                  return <String, Object>{
                    'running': running,
                    'status': status['status'] ?? 'Unknown',
                    'lastReceive': status['lastReceive'] ?? '',
                    'heartbeat': status['heartbeat'] ?? '',
                  };
                }(),
                builder: (context, snapshot) {
                  final running = snapshot.data?['running'] == true;
                  final status =
                      snapshot.data?['status'] as String? ?? 'Unknown';
                  final lastReceive = snapshot.data?['lastReceive'] as String?;
                  final lastReceiveText = _formatServiceTimestamp(lastReceive);
                  final subtitle = running
                      ? '$status${lastReceiveText.isEmpty ? '' : '\nLast data: $lastReceiveText'}'
                      : 'Not running';
                  return ListTile(
                    leading: Icon(
                      running
                          ? Icons.radio_button_checked
                          : Icons.stop_circle_outlined,
                      color: running ? Colors.green : null,
                    ),
                    title: Text(
                      running
                          ? 'Stop background collection'
                          : 'Start background collection',
                    ),
                    subtitle: Text(subtitle),
                    onTap: () async {
                      if (running) {
                        await brain.stopBackgroundCollection();
                      } else {
                        final deviceId = brain
                            .bleDeviceManager
                            ?.myBleDevice
                            .remoteId
                            .toString();
                        if (deviceId == null) return;
                        await brain.startBackgroundCollection(deviceId);
                      }
                      setDrawerState(() {});
                    },
                  );
                },
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.file_download),
            title: const Text('Export full database (JSON)'),
            onTap: () async {
              Navigator.pop(context);
              await brain.exportFullDatabaseJson();
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            onTap: () {
              Navigator.pop(context);
              showAboutDialog(
                context: context,
                applicationName: 'Polverine Companion',
                applicationVersion: brain.packageInfo?.version ?? '?.?.?',
                children: const [
                  Text(
                    'Collects BMV080 particulate matter and BME690 '
                    'environmental readings from a Polverine BLE sensor.',
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatServiceTimestamp(String? value) {
    if (value == null || value.isEmpty) return '';
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    final local = parsed.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}:${local.second.toString().padLeft(2, '0')}';
  }

  String _value(double? value, String unit) =>
      value == null ? '--' : '${value.toStringAsFixed(1)} $unit';

  TextStyle _pm25Style(double? value) =>
      TextStyle(color: value == null ? null : pm25Color(value));

  TextStyle _iaqStyle(double? value) =>
      TextStyle(color: value == null ? null : iaqColor(value));

  Widget _sensorPanel(PolverineSession session) {
    final particle = session.latestParticleReading;
    final environmental = session.latestEnvironmentalReading;
    final latest = session.readings.isEmpty
        ? null
        : session.readings.last.timestamp.toLocal();
    final timestamp = latest == null
        ? '--'
        : '${latest.year}-${latest.month.toString().padLeft(2, '0')}-${latest.day.toString().padLeft(2, '0')} '
              '${latest.hour.toString().padLeft(2, '0')}:${latest.minute.toString().padLeft(2, '0')}:${latest.second.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BMV080 particulate matter',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'PM2.5: ${_value(particle?.pm25, 'µg/m³')}',
                      style: _pm25Style(particle?.pm25),
                    ),
                    Text('PM10: ${_value(particle?.pm10, 'µg/m³')}'),
                    Text('PM1: ${_value(particle?.pm1, 'µg/m³')}'),
                    Text('Sensor: ${particle?.sensorId ?? '--'}'),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BME690 environment',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Temperature: ${_value(environmental?.temperature, '°C')}',
                    ),
                    Text('Humidity: ${_value(environmental?.humidity, '%')}'),
                    Text('Pressure: ${_value(environmental?.pressure, 'Pa')}'),
                    Text(
                      'IAQ: ${_value(environmental?.iaq, '')}',
                      style: _iaqStyle(environmental?.iaq),
                    ),
                    Text('CO₂: ${_value(environmental?.co2, 'ppm')}'),
                    Text('VOC: ${_value(environmental?.voc, '')}'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.center,
            child: Text(
              'Last received data: $timestamp',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    return StreamBuilder<PolverineSession>(
      stream: brain.readingStream.stream,
      initialData: brain.measurementSession,
      builder: (_, snapshot) {
        final session = snapshot.data ?? brain.measurementSession;
        return Column(
          children: [
            SizedBox(height: 205, child: _sensorPanel(session)),
            SizedBox(
              height: 150,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: EnvironmentalChartWidget(session.chartReadings),
              ),
            ),
            Expanded(
              child: StreamBuilder<LatLng>(
                stream: brain.latLngStream.stream,
                initialData: LatLng(startLatitude, startLongitude),
                builder: (_, positionSnapshot) {
                  final position =
                      positionSnapshot.data ??
                      LatLng(startLatitude, startLongitude);
                  brain.geolocationGranted =
                      brain.locationManager.hasLocationPermission;
                  return Stack(
                    children: [
                      if (brain.geolocationGranted)
                        Positioned.fill(child: mapWidget)
                      else
                        const Center(
                          child: Text(
                            'Waiting for location permission',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      Positioned(
                        top: 8,
                        left: 8,
                        right: 8,
                        child: Center(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                'Lat: ${position.latitude.toStringAsFixed(3)}, '
                                'Lng: ${position.longitude.toStringAsFixed(3)}',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _sendEmail() async {
    final email = Email(
      subject:
          'Polverine GeoJSON ${DateTime.now().toLocal().toIso8601String().substring(0, 19)}',
      body: 'Polverine data:\n\r${brain.serializeMarkers()}',
      isHTML: false,
    );
    await FlutterEmailSender.send(email);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar(),
      drawer: _drawer(),
      body: _body(),
      floatingActionButton: FloatingActionButton(
        onPressed: _sendEmail,
        tooltip: 'Export data',
        child: const Icon(Icons.email),
      ),
    );
  }
}
