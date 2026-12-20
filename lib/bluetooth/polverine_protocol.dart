import 'dart:convert';

import '../polverine/polverine_reading.dart';

const bleDevicePrefix = 'POLVERINE';
const bleServiceSerial = 'abf0';
const bleCharSerialNotify = 'abf2';

bool bluetoothUuidMatches(String uuid, String shortUuid) {
  final normalized = uuid.toLowerCase();
  return normalized == shortUuid ||
      normalized == '0000$shortUuid-0000-1000-8000-00805f9b34fb';
}

class BleJsonStreamParser {
  String _buffer = '';

  List<PolverineReading> add(List<int> bytes) {
    _buffer += utf8.decode(bytes, allowMalformed: true);
    final readings = <PolverineReading>[];
    while (_buffer.contains('\n')) {
      final newline = _buffer.indexOf('\n');
      final line = _buffer.substring(0, newline).trim();
      _buffer = _buffer.substring(newline + 1);
      if (line.isEmpty) continue;
      readings.add(PolverineReading.fromJson(jsonDecode(line)));
    }
    return readings;
  }
}
