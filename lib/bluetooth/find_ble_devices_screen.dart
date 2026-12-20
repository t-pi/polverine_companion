import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:material_ui/material_ui.dart';

import 'ble_protocol.dart';

class BleDeviceSelection {
  const BleDeviceSelection({
    required this.device,
    required this.advertisedName,
  });

  final BluetoothDevice device;
  final String advertisedName;
}

//
// Code below adapted from flutter_blue example
// https://github.com/pauldemarco/flutter_blue/
//
//Copyright 2017 Paul DeMarco. All rights reserved.
//
//Redistribution and use in source and binary forms, with or without
//modification, are permitted provided that the following conditions are
//met:
//
//* Redistributions of source code must retain the above copyright
//notice, this list of conditions and the following disclaimer.
//* Redistributions in binary form must reproduce the above
//copyright notice, this list of conditions and the following disclaimer
//in the documentation and/or other materials provided with the
//distribution.
//* Neither the name of Buffalo PC Inc. nor the names of its
//contributors may be used to endorse or promote products derived from
//this software without specific prior written permission.
//
//THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
//"AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
//LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
//A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
//OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
//SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
//LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
//DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
//THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
//(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
//OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

class FindBleDevicesScreen extends StatefulWidget {
  const FindBleDevicesScreen({super.key});

  @override
  State<FindBleDevicesScreen> createState() => _FindBleDevicesScreenState();
}

class _FindBleDevicesScreenState extends State<FindBleDevicesScreen> {
  @override
  void initState() {
    super.initState();
    _startScan();
  }

  Future<void> _startScan() async {
    try {
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 10),
        androidUsesFineLocation: true,
      );
    } on FlutterBluePlusException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Bluetooth scan failed: $error')));
    }
  }

  Future<void> _selectDevice(
    BluetoothDevice device,
    String advertisedName,
  ) async {
    try {
      await FlutterBluePlus.stopScan();
      if (mounted) {
        Navigator.of(context).pop(
          BleDeviceSelection(device: device, advertisedName: advertisedName),
        );
      }
    } on FlutterBluePlusException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not stop Bluetooth scan: $error')),
      );
    }
  }

  Widget _connectedDevices() {
    final devices = FlutterBluePlus.connectedDevices;
    if (devices.isEmpty) return const SizedBox.shrink();

    return Column(
      children: devices.map((device) {
        return ListTile(
          title: Text(
            device.platformName.isEmpty ? 'POLVERINE' : device.platformName,
          ),
          subtitle: Text(device.remoteId.toString()),
          trailing: FilledButton(
            onPressed: () => _selectDevice(device, device.platformName),
            child: const Text('RETURN'),
          ),
        );
      }).toList(),
    );
  }

  Widget _availableDevices() {
    return StreamBuilder<List<ScanResult>>(
      stream: FlutterBluePlus.scanResults,
      initialData: const [],
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ListTile(
            title: const Text('Unable to read Bluetooth scan results.'),
            subtitle: Text('${snapshot.error}'),
          );
        }
        return Column(
          children: (snapshot.data ?? const <ScanResult>[])
              .map(
                (result) => ScanResultTile(
                  result: result,
                  onTap: () => _selectDevice(
                    result.device,
                    result.advertisementData.advName.isNotEmpty
                        ? result.advertisementData.advName
                        : result.device.platformName,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _bluetoothOffWidget(BluetoothAdapterState state) {
    return Container(
      color: Colors.lightBlue,
      child: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Icon(
              Icons.bluetooth_disabled,
              size: 200.0,
              color: Colors.white54,
            ),
            Text(
              'Bluetooth adapter is ${state.name}.',
              style: Theme.of(context).primaryTextTheme.titleMedium
                  ?.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find BLE devices')),
      body: StreamBuilder<BluetoothAdapterState>(
        stream: FlutterBluePlus.adapterState,
        initialData: BluetoothAdapterState.unknown,
        builder: (context, snapshot) {
          final state = snapshot.data ?? BluetoothAdapterState.unknown;
          if (state != BluetoothAdapterState.on) {
            return _bluetoothOffWidget(state);
          }
          return SingleChildScrollView(
            child: Column(
              children: <Widget>[_connectedDevices(), _availableDevices()],
            ),
          );
        },
      ),
      floatingActionButton: StreamBuilder<bool>(
        stream: FlutterBluePlus.isScanning,
        initialData: false,
        builder: (context, snapshot) {
          if (snapshot.data ?? false) {
            return FloatingActionButton(
              onPressed: () => FlutterBluePlus.stopScan(),
              backgroundColor: Colors.red,
              child: const Icon(Icons.stop),
            );
          }
          return FloatingActionButton(
            onPressed: _startScan,
            child: const Icon(Icons.search),
          );
        },
      ),
    );
  }
}

class ScanResultTile extends StatelessWidget {
  const ScanResultTile({super.key, required this.result, this.onTap});

  final ScanResult result;
  final VoidCallback? onTap;

  bool get _isPolverine {
    final name = result.advertisementData.advName.isNotEmpty
        ? result.advertisementData.advName
        : result.device.platformName;
    return name.startsWith(bleDevicePrefix) &&
        result.advertisementData.serviceUuids.any(
          (uuid) => bluetoothUuidMatches(uuid.toString(), bleServiceSerial),
        );
  }

  Widget _buildTitle(BuildContext context) {
    final name = result.advertisementData.advName.isNotEmpty
        ? result.advertisementData.advName
        : result.device.platformName;
    if (name.isEmpty) return Text(result.device.remoteId.toString());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(name, overflow: TextOverflow.ellipsis),
        Text(
          result.device.remoteId.toString(),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildAdvRow(BuildContext context, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: 12.0),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodySmall
                  ?.apply(color: Colors.black),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }

  String _niceHexArray(List<int> bytes) {
    return '[${bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join(', ')}]'
        .toUpperCase();
  }

  String _niceManufacturerData(Map<int, List<int>> data) {
    return data.entries
        .map(
          (entry) =>
              '${entry.key.toRadixString(16).toUpperCase()}: ${_niceHexArray(entry.value)}',
        )
        .join(', ');
  }

  String _niceServiceData(Map<Guid, List<int>> data) {
    return data.entries
        .map(
          (entry) =>
              '${entry.key.toString().toUpperCase()}: ${_niceHexArray(entry.value)}',
        )
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final advertisement = result.advertisementData;
    return ExpansionTile(
      title: _buildTitle(context),
      leading: Text(result.rssi.toString()),
      trailing: _isPolverine
          ? FilledButton(onPressed: onTap, child: const Text('SELECT'))
          : const SizedBox.shrink(),
      children: <Widget>[
        _buildAdvRow(context, 'Complete Local Name', advertisement.advName),
        _buildAdvRow(
          context,
          'Tx Power Level',
          '${advertisement.txPowerLevel ?? 'N/A'}',
        ),
        _buildAdvRow(
          context,
          'Manufacturer Data',
          _niceManufacturerData(advertisement.manufacturerData).isEmpty
              ? 'N/A'
              : _niceManufacturerData(advertisement.manufacturerData),
        ),
        _buildAdvRow(
          context,
          'Service UUIDs',
          advertisement.serviceUuids.isEmpty
              ? 'N/A'
              : advertisement.serviceUuids.join(', ').toUpperCase(),
        ),
        _buildAdvRow(
          context,
          'Service Data',
          _niceServiceData(advertisement.serviceData).isEmpty
              ? 'N/A'
              : _niceServiceData(advertisement.serviceData),
        ),
      ],
    );
  }
}
