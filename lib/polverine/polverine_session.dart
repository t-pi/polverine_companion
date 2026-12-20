import 'polverine_reading.dart';

class PolverineSession {
  PolverineSession({
    this.maximumReadings = 100,
    this.maximumAggregatedReadings = 100,
    this.aggregationWindow = const Duration(minutes: 5),
  });

  final int maximumReadings;
  final int maximumAggregatedReadings;
  final Duration aggregationWindow;
  final List<PolverineReading> readings = <PolverineReading>[];
  final List<PolverineReading> aggregatedReadings = <PolverineReading>[];
  final List<PolverineReading> _pendingReadings = <PolverineReading>[];

  List<PolverineReading> get chartReadings => <PolverineReading>[
    ...aggregatedReadings,
    ..._pendingReadings,
  ];

  PolverineReading? get latestParticleReading {
    for (final reading in readings.reversed) {
      if (reading.isParticleReading) return reading;
    }
    return null;
  }

  PolverineReading? get latestEnvironmentalReading {
    for (final reading in readings.reversed) {
      if (reading.isEnvironmentalReading) return reading;
    }
    return null;
  }

  void record(PolverineReading reading) {
    readings.add(reading);
    _pendingReadings.add(reading);
    if (readings.length > maximumReadings) {
      readings.removeRange(0, readings.length - maximumReadings);
    }

    if (_isCompleteAggregationWindow()) {
      _aggregatePendingReadings();
    }
  }

  bool _isCompleteAggregationWindow() {
    if (_pendingReadings.isEmpty) return false;
    final windowEnd = _pendingReadings.first.timestamp.add(aggregationWindow);
    final latestByTopic = <String, PolverineReading>{};
    for (final pending in _pendingReadings) {
      latestByTopic[pending.topic] = pending;
    }
    return latestByTopic['bmv080'] != null &&
        latestByTopic['bme690'] != null &&
        latestByTopic['bmv080']!.timestamp.compareTo(windowEnd) >= 0 &&
        latestByTopic['bme690']!.timestamp.compareTo(windowEnd) >= 0;
  }

  void _aggregatePendingReadings() {
    final readingsByTopic = <String, List<PolverineReading>>{};
    for (final reading in _pendingReadings) {
      readingsByTopic.putIfAbsent(reading.topic, () => []).add(reading);
    }

    for (final topicReadings in readingsByTopic.values) {
      final latest = topicReadings.last;
      aggregatedReadings.add(
        PolverineReading(
          timestamp: topicReadings.first.timestamp,
          topic: latest.topic,
          sensorId: latest.sensorId,
          runtimeSeconds: _average(
            topicReadings,
            (reading) => reading.runtimeSeconds,
          ),
          pm10: _average(topicReadings, (reading) => reading.pm10),
          pm25: _average(topicReadings, (reading) => reading.pm25),
          pm1: _average(topicReadings, (reading) => reading.pm1),
          obstructed: latest.obstructed,
          outOfRange: latest.outOfRange,
          temperature: _average(
            topicReadings,
            (reading) => reading.temperature,
          ),
          pressure: _average(topicReadings, (reading) => reading.pressure),
          humidity: _average(topicReadings, (reading) => reading.humidity),
          iaq: _average(topicReadings, (reading) => reading.iaq),
          iaqAccuracy: _average(
            topicReadings,
            (reading) => reading.iaqAccuracy,
          ),
          co2: _average(topicReadings, (reading) => reading.co2),
          voc: _average(topicReadings, (reading) => reading.voc),
        ),
      );
    }

    if (aggregatedReadings.length > maximumAggregatedReadings) {
      aggregatedReadings.removeRange(
        0,
        aggregatedReadings.length - maximumAggregatedReadings,
      );
    }
    _pendingReadings.clear();
  }

  static double? _average(
    List<PolverineReading> readings,
    double? Function(PolverineReading) selector,
  ) {
    final values = readings
        .map(selector)
        .whereType<double>()
        .toList(growable: false);
    if (values.isEmpty) return null;
    return values.reduce((sum, value) => sum + value) / values.length;
  }

  void clear() {
    readings.clear();
    aggregatedReadings.clear();
    _pendingReadings.clear();
  }
}
