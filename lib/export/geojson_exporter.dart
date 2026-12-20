import 'dart:convert';

class GeoJsonExporter {
  final List<_GeoJsonPointFeature> _features = <_GeoJsonPointFeature>[];

  void addPoint({
    required String name,
    required int colorArgb,
    required Map<String, Object?> properties,
    required double longitude,
    required double latitude,
  }) {
    _features.add(
      _GeoJsonPointFeature(
        name: name,
        color: '#${colorArgb.toRadixString(16).padLeft(8, '0').substring(2)}',
        properties: properties,
        longitude: longitude,
        latitude: latitude,
      ),
    );
  }

  String serialize() => jsonEncode({
    'type': 'FeatureCollection',
    'features': _features.map((feature) => feature.toJson()).toList(),
  });

  void clear() => _features.clear();
}

class _GeoJsonPointFeature {
  const _GeoJsonPointFeature({
    required this.name,
    required this.color,
    required this.properties,
    required this.longitude,
    required this.latitude,
  });

  final String name;
  final String color;
  final Map<String, Object?> properties;
  final double longitude;
  final double latitude;

  Map<String, Object> toJson() => {
    'type': 'Feature',
    'properties': <String, Object?>{
      'name': name,
      'marker-color': color,
      'marker-size': 'small',
      ...properties,
    },
    'geometry': {
      'type': 'Point',
      'coordinates': [longitude, latitude],
    },
  };
}
