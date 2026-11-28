import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:travel_app/core/extensions/context_theme.dart';
import 'package:travel_app/features/trip/screen/full_route_map_screen.dart';

class TripMapWidget extends StatelessWidget {
  final double currentLat;
  final double currentLng;
  final double destinationLat;
  final double destinationLng;
  final String destinationName;
  final List<TripMapPoint> activityPoints;
  final double height;

  const TripMapWidget({
    super.key,
    required this.currentLat,
    required this.currentLng,
    required this.destinationLat,
    required this.destinationLng,
    required this.destinationName,
    this.activityPoints = const [],
    this.height = 250,
  });

  static TileLayer mapTiles() {
    return TileLayer(
      urlTemplate:
          'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
      subdomains: const ['a', 'b', 'c', 'd'],
      userAgentPackageName: 'com.taidev.travel_app',
    );
  }

  static bool isValidPoint(double lat, double lng) {
    return lat.abs() > 0.01 && lng.abs() > 0.01;
  }

  @override
  Widget build(BuildContext context) {
    final endPoint = LatLng(destinationLat, destinationLng);
    final hasStart = isValidPoint(currentLat, currentLng);
    final startPoint = hasStart ? LatLng(currentLat, currentLng) : null;

    final points = <LatLng>[
      if (startPoint != null) startPoint,
      if (isValidPoint(destinationLat, destinationLng)) endPoint,
      ...activityPoints.map((point) => LatLng(point.lat, point.lng)),
    ];

    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    final mapOptions = points.length == 1
        ? MapOptions(
            initialCenter: points.first,
            initialZoom: 13,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          )
        : MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(36),
              maxZoom: 14,
            ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          );

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FullRouteMapScreen(
              currentLat: currentLat,
              currentLng: currentLng,
              destinationLat: destinationLat,
              destinationLng: destinationLng,
              destinationName: destinationName,
              activityPoints: activityPoints,
            ),
          ),
        );
      },
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F0E8),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: FlutterMap(
                  options: mapOptions,
                  children: [
                    mapTiles(),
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
                              const Icon(
                                Icons.location_on,
                                color: Colors.red,
                                size: 30,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 2,
                                    ),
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
              ),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.zoom_out_map, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Bấm để xem chi tiết lộ trình',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
