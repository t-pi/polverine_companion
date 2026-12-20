import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:polverine_companion/bluetooth/polverine_protocol.dart';

void main() {
  test('matches the Polverine custom serial service UUID', () {
    expect(
      bluetoothUuidMatches(
        '0000abf0-0000-1000-8000-00805f9b34fb',
        bleServiceSerial,
      ),
      isTrue,
    );
    expect(
      bluetoothUuidMatches(
        '0000abf2-0000-1000-8000-00805f9b34fb',
        bleCharSerialNotify,
      ),
      isTrue,
    );
  });

  test('parses complete JSON lines from fragmented BLE chunks', () {
    final parser = BleJsonStreamParser();
    final message =
        '{"topic":"bmv080","data":{"ID":"54ADD8","R":9131.2,"PM10":32,"PM25":24,"PM1":11,"obst":"no","omr":"no","T":11.1}}\n';
    final bytes = utf8.encode(message);
    final split = bytes.length ~/ 2;

    expect(parser.add(bytes.sublist(0, split)), isEmpty);
    final readings = parser.add(bytes.sublist(split));

    expect(readings, hasLength(1));
    expect(readings.single.topic, 'bmv080');
    expect(readings.single.sensorId, '54ADD8');
    expect(readings.single.pm25, 24);
  });

  test('parses BME690 environmental values', () {
    final parser = BleJsonStreamParser();
    final message =
        '{"topic":"bme690","data":{"ID":"54ADD8","R":8556.6,"T":6.25,"P":98956.57,"H":98.75,"IAQ":73.9,"ACC":3,"CO2":1026.85,"VOC":1.76}}\n';

    final readings = parser.add(utf8.encode(message));

    expect(readings.single.temperature, 6.25);
    expect(readings.single.pressure, 98956.57);
    expect(readings.single.humidity, 98.75);
    expect(readings.single.iaq, 73.9);
  });
}
