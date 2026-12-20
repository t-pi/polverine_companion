import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../map/map_config.dart';

class LocationManager {
  LocationManager({required this.onPosUpdate, required this.onError});

  final Geocoding _geocoding = Geocoding();
  Position? myPos;
  final ValueChanged<Position> onPosUpdate;
  final void Function(Object) onError;
  String myAddress = '';
  StreamSubscription<Position>? posStream;
  bool hasLocationPermission = false;
  bool _stopped = false;

  LatLng get myLatLng => LatLng(
    myPos?.latitude ?? startLatitude,
    myPos?.longitude ?? startLongitude,
  );

  Future<void> startLocationManager() async {
    if (_stopped) return;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (_stopped) return;
    hasLocationPermission =
        permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    if (!hasLocationPermission) return;

    posStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen(_updatePosition);
    await updateLocation();
  }

  Future<void> updateLocation() async {
    if (_stopped) return;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (_stopped) return;
    hasLocationPermission =
        permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    if (!hasLocationPermission) return;

    final position = await Geolocator.getCurrentPosition();
    await _updatePosition(position);
  }

  Future<void> _updatePosition(Position position) async {
    if (_stopped) return;
    myPos = position;
    onPosUpdate(position);
    if (_stopped) return;
    await getAddressInfo();
  }

  Future<void> stopLocationManager() async {
    _stopped = true;
    await posStream?.cancel();
    posStream = null;
  }

  String get positionInfo {
    final position = myPos;
    if (position == null) return 'no position set';
    return 'lat: ${position.latitude.toStringAsFixed(3)}, long: ${position.longitude.toStringAsFixed(3)}';
  }

  Future<void> getAddressInfo() async {
    final position = myPos;
    if (position == null) {
      myAddress = '';
      return;
    }

    List<Placemark> places;
    try {
      places = await _geocoding.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
    } catch (error) {
      myAddress = '';
      onError(error);
      return;
    }
    if (places.isEmpty) {
      myAddress = '';
      return;
    }

    final place = places.first;
    myAddress = [
      place.thoroughfare,
      place.name,
      place.locality,
    ].whereType<String>().where((part) => part.isNotEmpty).join(', ');
  }

  String get timestampInfo =>
      myPos?.timestamp.toLocal().toIso8601String().substring(0, 19) ?? '';
}
