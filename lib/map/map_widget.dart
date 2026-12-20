import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../companion/companion_controller.dart';
import 'map_config.dart';

class MapWidget extends StatefulWidget {
  const MapWidget(this.geigerBrain, {super.key});

  final PolverineBrain geigerBrain;

  @override
  State<MapWidget> createState() => _MapWidgetState();
}

class _MapWidgetState extends State<MapWidget> {
  late final MapController _mapController;
  late final StreamSubscription<LatLng> _positionSubscription;
  LatLng? _pendingCenter;
  LatLng? _currentPosition;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _positionSubscription = widget.geigerBrain.latLngStream.stream.listen(
      _centerMap,
    );
  }

  void _centerMap(LatLng position) {
    _currentPosition = position;
    if (_mapReady) {
      _mapController.move(position, _mapController.camera.zoom);
    } else {
      _pendingCenter = position;
    }
  }

  void _centerOnCurrentPosition() {
    final position = _currentPosition;
    if (position == null || !_mapReady) return;

    _mapController.move(position, _mapController.camera.zoom);
  }

  Future<void> _updateAndCenter() async {
    await widget.geigerBrain.locationManager.updateLocation();
    _centerOnCurrentPosition();
  }

  @override
  void dispose() {
    _positionSubscription.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(startLatitude, startLongitude),
              initialZoom: 14.0,
              onMapReady: () {
                _mapReady = true;
                final pendingCenter = _pendingCenter;
                if (pendingCenter != null) {
                  _mapController.move(
                    pendingCenter,
                    _mapController.camera.zoom,
                  );
                  _pendingCenter = null;
                }
              },
            ),
            children: <Widget>[
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'eu.pirks.polverinecompanion',
              ),
              StreamBuilder<List<Marker>>(
                stream: widget.geigerBrain.markerStream.stream,
                initialData: widget.geigerBrain.mapMarkers,
                builder: (context, snapshot) {
                  return MarkerLayer(
                    markers: snapshot.data ?? const <Marker>[],
                  );
                },
              ),
            ],
          ),
        ),
        Positioned(
          right: 8.0,
          top: 0.0,
          bottom: 0.0,
          child: Align(
            alignment: Alignment.centerRight,
            child: FloatingActionButton.small(
              heroTag: 'center-map-on-location',
              tooltip: 'Update and center map on current location',
              onPressed: _updateAndCenter,
              child: const Icon(Icons.my_location),
            ),
          ),
        ),
      ],
    );
  }
}
