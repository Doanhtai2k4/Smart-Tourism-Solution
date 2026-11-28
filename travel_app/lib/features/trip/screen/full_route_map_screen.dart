import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:travel_app/core/extensions/context_theme.dart';

class TripMapPoint {
  final double lat;
  final double lng;
  final String label;

  const TripMapPoint({
    required this.lat,
    required this.lng,
    required this.label,
  });
}

class FullRouteMapScreen extends StatelessWidget {
  final double currentLat;
  final double currentLng;
  final double destinationLat;
  final double destinationLng;
  final String destinationName;
  final List<TripMapPoint> activityPoints;

  const FullRouteMapScreen({
    super.key,
    required this.currentLat,
    required this.currentLng,
    required this.destinationLat,
    required this.destinationLng,
    required this.destinationName,
    this.activityPoints = const [],
  });

  @override
  Widget build(BuildContext context) {
    final hasStart = _isValidPoint(currentLat, currentLng);
    final startPoint = hasStart ? LatLng(currentLat, currentLng) : null;
    final endPoint = LatLng(destinationLat, destinationLng);
    final points = <LatLng>[
      if (startPoint != null) startPoint,
      if (_isValidPoint(destinationLat, destinationLng)) endPoint,
      ...activityPoints.map((point) => LatLng(point.lat, point.lng)),
    ];

    final mapOptions = points.length <= 1
        ? MapOptions(
            initialCenter: points.isEmpty ? endPoint : points.first,
            initialZoom: 13,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all,
            ),
          )
        : MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(50),
              maxZoom: 14,
            ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all,
            ),
          );

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            options: mapOptions,
            children: [
              TileLayer(
                urlTemplate:
                    'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.taidev.travel_app',
              ),
              if (startPoint != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [startPoint, endPoint],
                      color: context.colors.primary,
                      strokeWidth: 4,
                      pattern: StrokePattern.dashed(segments: [10, 5]),
                      strokeCap: StrokeCap.round,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (startPoint != null)
                    Marker(
                      point: startPoint,
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.my_location,
                        color: context.colors.primary,
                        size: 24,
                      ),
                    ),
                  ...activityPoints.map(
                    (point) => Marker(
                      point: LatLng(point.lat, point.lng),
                      width: 28,
                      height: 28,
                      child: const Icon(
                        Icons.place,
                        color: Color(0xFF0F766E),
                        size: 26,
                      ),
                    ),
                  ),
                  Marker(
                    point: endPoint,
                    width: 150,
                    height: 60,
                    child: Column(
                      children: [
                        const Icon(Icons.location_on, color: Colors.red, size: 30),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 2),
                            ],
                          ),
                          child: Text(
                            destinationName,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 16,
            left: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black87),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool _isValidPoint(double lat, double lng) {
  return lat.abs() > 0.01 && lng.abs() > 0.01;
}
