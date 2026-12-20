class PolverineReading {
  const PolverineReading({
    required this.timestamp,
    required this.topic,
    required this.sensorId,
    this.runtimeSeconds,
    this.pm10,
    this.pm25,
    this.pm1,
    this.obstructed,
    this.outOfRange,
    this.temperature,
    this.pressure,
    this.humidity,
    this.iaq,
    this.iaqAccuracy,
    this.co2,
    this.voc,
    this.latitude,
    this.longitude,
    this.locationTimestamp,
  });

  final DateTime timestamp;
  final String topic;
  final String sensorId;
  final double? runtimeSeconds;
  final double? pm10;
  final double? pm25;
  final double? pm1;
  final bool? obstructed;
  final bool? outOfRange;
  final double? temperature;
  final double? pressure;
  final double? humidity;
  final double? iaq;
  final double? iaqAccuracy;
  final double? co2;
  final double? voc;
  final double? latitude;
  final double? longitude;
  final DateTime? locationTimestamp;

  bool get isParticleReading => topic == 'bmv080';
  bool get isEnvironmentalReading => topic == 'bme690';

  factory PolverineReading.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException(
        'The Polverine message is not a JSON object.',
      );
    }

    final topic = json['topic'];
    final data = json['data'];
    if (topic is! String || data is! Map) {
      throw const FormatException(
        'The Polverine message is missing topic or data.',
      );
    }

    final sensorId = data['ID'];
    if (sensorId is! String) {
      throw const FormatException(
        'The Polverine message is missing a sensor ID.',
      );
    }

    return PolverineReading(
      timestamp: DateTime.now(),
      topic: topic,
      sensorId: sensorId,
      runtimeSeconds: _number(data['R']),
      pm10: _number(data['PM10']),
      pm25: _number(data['PM25']),
      pm1: _number(data['PM1']),
      obstructed: _boolean(data['obst']),
      outOfRange: _boolean(data['omr']),
      temperature: _number(data['T']),
      pressure: _number(data['P']),
      humidity: _number(data['H']),
      iaq: _number(data['IAQ']),
      iaqAccuracy: _number(data['ACC']),
      co2: _number(data['CO2']),
      voc: _number(data['VOC']),
      latitude: null,
      longitude: null,
      locationTimestamp: null,
    );
  }

  factory PolverineReading.fromMap(Map<String, Object?> map) {
    return PolverineReading(
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      topic: map['topic'] as String,
      sensorId: map['sensor_id'] as String,
      runtimeSeconds: map['runtime_seconds'] as double?,
      pm10: map['pm10'] as double?,
      pm25: map['pm25'] as double?,
      pm1: map['pm1'] as double?,
      obstructed: _mapBoolean(map['obstructed']),
      outOfRange: _mapBoolean(map['out_of_range']),
      temperature: map['temperature'] as double?,
      pressure: map['pressure'] as double?,
      humidity: map['humidity'] as double?,
      iaq: map['iaq'] as double?,
      iaqAccuracy: map['iaq_accuracy'] as double?,
      co2: map['co2'] as double?,
      voc: map['voc'] as double?,
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
      locationTimestamp: map['location_timestamp'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              map['location_timestamp'] as int,
            ),
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'timestamp': timestamp.millisecondsSinceEpoch,
    'topic': topic,
    'sensor_id': sensorId,
    'runtime_seconds': runtimeSeconds,
    'pm10': pm10,
    'pm25': pm25,
    'pm1': pm1,
    'obstructed': obstructed == null ? null : (obstructed! ? 1 : 0),
    'out_of_range': outOfRange == null ? null : (outOfRange! ? 1 : 0),
    'temperature': temperature,
    'pressure': pressure,
    'humidity': humidity,
    'iaq': iaq,
    'iaq_accuracy': iaqAccuracy,
    'co2': co2,
    'voc': voc,
    'latitude': latitude,
    'longitude': longitude,
    'location_timestamp': locationTimestamp?.millisecondsSinceEpoch,
  };

  PolverineReading copyWith({
    double? latitude,
    double? longitude,
    DateTime? locationTimestamp,
  }) {
    return PolverineReading(
      timestamp: timestamp,
      topic: topic,
      sensorId: sensorId,
      runtimeSeconds: runtimeSeconds,
      pm10: pm10,
      pm25: pm25,
      pm1: pm1,
      obstructed: obstructed,
      outOfRange: outOfRange,
      temperature: temperature,
      pressure: pressure,
      humidity: humidity,
      iaq: iaq,
      iaqAccuracy: iaqAccuracy,
      co2: co2,
      voc: voc,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationTimestamp: locationTimestamp ?? this.locationTimestamp,
    );
  }

  static double? _number(Object? value) =>
      value is num ? value.toDouble() : null;

  static bool? _boolean(Object? value) {
    if (value == 'yes') return true;
    if (value == 'no') return false;
    return null;
  }

  static bool? _mapBoolean(Object? value) {
    if (value is int) return value == 1;
    return null;
  }
}
