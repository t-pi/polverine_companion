import 'package:flutter_test/flutter_test.dart';
import 'package:polverine_companion/polverine/polverine_reading.dart';
import 'package:polverine_companion/polverine/polverine_session.dart';

void main() {
  test('keeps latest readings by sensor topic', () {
    final session = PolverineSession();
    session.record(
      PolverineReading(
        timestamp: DateTime(2026),
        topic: 'bmv080',
        sensorId: '54ADD8',
        pm25: 10,
      ),
    );
    session.record(
      PolverineReading(
        timestamp: DateTime(2026, 1, 1, 0, 1),
        topic: 'bme690',
        sensorId: '54ADD8',
        iaq: 50,
      ),
    );

    expect(session.latestParticleReading?.pm25, 10);
    expect(session.latestEnvironmentalReading?.iaq, 50);
  });

  test('aggregates PM2.5 and IAQ readings after five minutes', () {
    final session = PolverineSession();
    final start = DateTime(2026);

    for (var minute = 0; minute <= 5; minute++) {
      session.record(
        PolverineReading(
          timestamp: start.add(Duration(minutes: minute)),
          topic: 'bmv080',
          sensorId: '54ADD8',
          pm25: minute.toDouble(),
        ),
      );
      session.record(
        PolverineReading(
          timestamp: start.add(Duration(minutes: minute)),
          topic: 'bme690',
          sensorId: '54ADD8',
          iaq: 50 + minute.toDouble(),
        ),
      );
    }

    expect(session.aggregatedReadings, hasLength(2));
    expect(session.aggregatedReadings[0].pm25, 2.5);
    expect(session.aggregatedReadings[1].iaq, 52.5);
    expect(session.chartReadings, hasLength(2));
  });
}
