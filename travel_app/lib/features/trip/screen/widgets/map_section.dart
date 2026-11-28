import 'package:flutter/material.dart';
import 'package:travel_app/core/extensions/context_l10n.dart';
import 'package:travel_app/features/addtrip/models/travel_gemini_response.dart';
import 'package:travel_app/features/trip/screen/full_route_map_screen.dart';
import 'package:travel_app/features/trip/screen/widgets/section_header.dart';
import 'package:travel_app/features/trip/screen/widgets/trip_map_widget.dart';

class MapSection extends StatelessWidget {
  final double currentLat;
  final double currentLng;
  final double destinationLat;
  final double destinationLng;
  final String destinationName;
  final List<DayPlan> dailyPlan;

  const MapSection({
    super.key,
    required this.currentLat,
    required this.currentLng,
    required this.destinationLat,
    required this.destinationLng,
    required this.destinationName,
    this.dailyPlan = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (!TripMapWidget.isValidPoint(destinationLat, destinationLng)) {
      return const SizedBox.shrink();
    }

    final activityPoints = <TripMapPoint>[];
    for (final day in dailyPlan) {
      for (final activity in day.activities) {
        final lat = activity.latitude;
        final lng = activity.longitude;
        if (lat == null || lng == null) continue;
        if (!TripMapWidget.isValidPoint(lat, lng)) continue;
        activityPoints.add(
          TripMapPoint(lat: lat, lng: lng, label: activity.title),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          icon: Icons.map_outlined,
          title: context.l10n.dailyItinerary,
        ),
        const SizedBox(height: 16),
        TripMapWidget(
          currentLat: currentLat,
          currentLng: currentLng,
          destinationLat: destinationLat,
          destinationLng: destinationLng,
          destinationName: destinationName,
          activityPoints: activityPoints,
          height: 250,
        ),
      ],
    );
  }
}
