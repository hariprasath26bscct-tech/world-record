import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../services/device_location.dart';

class RoutePickerScreen extends StatefulWidget {
  const RoutePickerScreen({super.key});

  @override
  State<RoutePickerScreen> createState() => _RoutePickerScreenState();
}

class _RoutePickerScreenState extends State<RoutePickerScreen> {
  static const _fallbackCenter = LatLng(20.5937, 78.9629);
  final _mapController = MapController();
  LatLng? _pickup;
  LatLng? _dropoff;
  List<LatLng> _routePoints = [];
  double? _routeDistanceKm;
  bool _selectingPickup = true;
  bool _isLoadingLocation = false;
  bool _isLoadingRoute = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerOnCurrentLocation());
  }

  Future<void> _centerOnCurrentLocation() async {
    try {
      final position = await DeviceLocation.currentPosition();
      if (!mounted) return;
      _mapController.move(
        LatLng(position.latitude, position.longitude),
        15,
      );
    } on Exception catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  void _selectPoint(LatLng point) {
    setState(() {
      if (_selectingPickup) {
        _pickup = point;
        _routeDistanceKm = null;
        _routePoints = [];
      } else {
        _dropoff = point;
        _routeDistanceKm = null;
        _routePoints = [];
      }
    });
  }

  Future<void> _useCurrentLocationAsPickup() async {
    setState(() {
      _isLoadingLocation = true;
      _error = null;
    });
    try {
      final position = await DeviceLocation.currentPosition();
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() {
        _pickup = point;
        _selectingPickup = false;
        _routeDistanceKm = null;
        _routePoints = [];
      });
      _mapController.move(point, 15);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _loadRoadRoute() async {
    final pickup = _pickup!;
    final dropoff = _dropoff!;
    setState(() {
      _isLoadingRoute = true;
      _error = null;
    });
    try {
      final path =
          '${pickup.longitude},${pickup.latitude};'
          '${dropoff.longitude},${dropoff.latitude}';
      final response = await http.get(
        Uri.https('router.project-osrm.org', '/route/v1/driving/$path', {
          'overview': 'full',
          'geometries': 'geojson',
        }),
      );
      if (response.statusCode != 200) {
        throw const FormatException('The routing service is unavailable.');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>;
      if (routes.isEmpty) {
        throw const FormatException('No road route was found for these points.');
      }
      final route = routes.first as Map<String, dynamic>;
      final distanceMeters = (route['distance'] as num).toDouble();
      final geometry = route['geometry'] as Map<String, dynamic>;
      final coordinates = geometry['coordinates'] as List<dynamic>;
      final points = coordinates.map((coordinate) {
        final pair = coordinate as List<dynamic>;
        return LatLng(
          (pair[1] as num).toDouble(),
          (pair[0] as num).toDouble(),
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _routeDistanceKm = distanceMeters / 1000;
        _routePoints = points;
      });
    } on Exception catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'Could not load the road route. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingRoute = false);
    }
  }

  Marker _marker(LatLng point, String label, IconData icon, Color color) {
    return Marker(
      point: point,
      width: 100,
      height: 70,
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(label, style: const TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final center = _pickup ?? _dropoff ?? _fallbackCenter;
    return Scaffold(
      appBar: AppBar(title: const Text('Choose trip points')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              children: [
                const Text(
                  'Tap the map to set the selected point. Road routing sends '
                  'these points to the public OSRM service.',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            setState(() => _selectingPickup = true),
                        icon: Icon(
                          Icons.trip_origin,
                          color: _selectingPickup ? colors.primary : null,
                        ),
                        label: Text(
                          _pickup == null ? 'Set pickup' : 'Pickup selected',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            setState(() => _selectingPickup = false),
                        icon: const Icon(Icons.location_on_outlined),
                        label: Text(
                          _dropoff == null ? 'Set drop' : 'Drop selected',
                        ),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _isLoadingLocation
                        ? null
                        : _useCurrentLocationAsPickup,
                    icon: _isLoadingLocation
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: const Text('Use current location as pickup'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: 5,
                onTap: (_, point) => _selectPoint(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.rainwater_calculator',
                ),
                if (_routePoints.isNotEmpty)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routePoints,
                        strokeWidth: 4,
                        color: colors.primary,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (_pickup case final pickup?)
                      _marker(
                        pickup,
                        'Pickup',
                        Icons.trip_origin,
                        colors.primary,
                      ),
                    if (_dropoff case final dropoff?)
                      _marker(
                        dropoff,
                        'Drop',
                        Icons.location_on,
                        colors.error,
                      ),
                  ],
                ),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                _error!,
                style: TextStyle(color: colors.error),
                textAlign: TextAlign.center,
              ),
            ),
          if (_routeDistanceKm != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Road distance: ${_routeDistanceKm!.toStringAsFixed(2)} km',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _pickup == null || _dropoff == null || _isLoadingRoute
                        ? null
                        : _loadRoadRoute,
                    child: Text(
                      _isLoadingRoute ? 'Finding route…' : 'Get road distance',
                    ),
                  ),
                ),
                if (_routeDistanceKm != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, _routeDistanceKm),
                      child: const Text('Use distance'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
