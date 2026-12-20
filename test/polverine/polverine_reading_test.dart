import 'package:flutter_test/flutter_test.dart';
import 'package:polverine_companion/polverine/polverine_reading.dart';

void main() {
  test('stores and restores location with a sensor reading', () {
    final locationTime = DateTime.utc(2026, 12, 14, 0, 30);
    final reading =
        PolverineReading(
          timestamp: DateTime.utc(2026, 12, 14, 0, 31),
          topic: 'bme690',
          sensorId: '54ADD8',
          iaq: 73.9,
        ).copyWith(
          latitude: 48.755757,
          longitude: 9.190172,
          locationTimestamp: locationTime,
        );

    final restored = PolverineReading.fromMap(reading.toMap());

    expect(restored.latitude, 48.755757);
    expect(restored.longitude, 9.190172);
    expect(restored.locationTimestamp?.toUtc(), locationTime);
    expect(restored.iaq, 73.9);
  });
}
