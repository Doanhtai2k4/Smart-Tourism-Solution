import 'package:flutter/material.dart';
import 'package:travel_app/core/extensions/context_l10n.dart';
import 'package:travel_app/features/addtrip/models/travel_gemini_response.dart';
import 'package:travel_app/features/trip/screen/widgets/section_header.dart';
import 'package:url_launcher/url_launcher.dart';

import 'detail_row.dart';

class AccommodationSection extends StatelessWidget {
  final List<AccommodationSuggestion> suggestions;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final int totalPeople;

  const AccommodationSection({
    super.key,
    required this.suggestions,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.totalPeople,
  });

  List<AccommodationSuggestion> _fallbackSuggestions() {
    final adults = totalPeople < 1 ? 1 : totalPeople;
    final rooms = (adults + 1) ~/ 2;
    final checkin = startDate.toIso8601String().split('T').first;
    final checkout = endDate.toIso8601String().split('T').first;
    final bookingUrl = Uri.https(
      'www.booking.com',
      '/searchresults.html',
      {
        'ss': destination,
        'group_adults': '$adults',
        'no_rooms': '$rooms',
        'checkin': checkin,
        'checkout': checkout,
      },
    );
    final agodaUrl = Uri.https('www.google.com', '/search', {
      'q':
          'site:agoda.com hotels in $destination $checkin $checkout '
          '$adults adults $rooms rooms',
    });
    final googleHotelsUrl = Uri.https('www.google.com', '/travel/search', {
      'q': 'hotels in $destination for $adults adults',
      'checkin': checkin,
      'checkout': checkout,
    });

    return [
      AccommodationSuggestion(
        name: 'Tìm chỗ nghỉ trên Booking.com',
        type: 'Tìm giá và phòng trống',
        location: destination,
        priceRange:
            'Mở Booking.com để xem giá và tình trạng phòng theo ngày.',
        sourceUrl: bookingUrl.toString(),
      ),
      AccommodationSuggestion(
        name: 'Tìm chỗ nghỉ trên Agoda',
        type: 'Tìm giá và phòng trống',
        location: destination,
        priceRange: 'Tìm lựa chọn Agoda theo điểm đến và ngày chuyến đi.',
        sourceUrl: agodaUrl.toString(),
      ),
      AccommodationSuggestion(
        name: 'Tìm chỗ nghỉ trên Google Hotels',
        type: 'So sánh nơi lưu trú',
        location: destination,
        priceRange: 'Mở Google Hotels để xem giá từ các nhà cung cấp.',
        sourceUrl: googleHotelsUrl.toString(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cards = suggestions.isEmpty
        ? _fallbackSuggestions()
        : suggestions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          icon: Icons.hotel_outlined,
          title: context.l10n.accommodation,
        ),
        const SizedBox(height: 16),
        ...cards.map((suggestion) {
          return AccommodationCard(
            name: suggestion.name,
            type: suggestion.type,
            location: suggestion.location,
            priceRange: suggestion.priceRange,
            sourceUrl: suggestion.sourceUrl,
          );
        }),
      ],
    );
  }
}

class AccommodationCard extends StatelessWidget {
  final String name;
  final String type;
  final String location;
  final String priceRange;
  final String? sourceUrl;

  const AccommodationCard({
    super.key,
    required this.name,
    required this.type,
    required this.location,
    required this.priceRange,
    this.sourceUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF2196F3).withAlpha(25),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2196F3).withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.apartment,
                  color: Color(0xFF2196F3),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      priceRange,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DetailRow(
            icon: Icons.location_on_outlined,
            label: context.l10n.location,
            value: location,
          ),
          const SizedBox(height: 8),
          DetailRow(
            icon: Icons.hotel_class_outlined,
            label: context.l10n.place_categories,
            value: type,
          ),
          if (sourceUrl != null && sourceUrl!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final uri = Uri.tryParse(sourceUrl!);
                  if (uri == null ||
                      !const {'http', 'https'}.contains(uri.scheme) ||
                      uri.host.isEmpty) {
                    return;
                  }
                  try {
                    final opened = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (opened || !context.mounted) return;
                  } catch (error) {
                    debugPrint('Unable to open lodging link: $error');
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Không thể mở liên kết đặt chỗ'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new),
                label: const Text('Kiểm tra chỗ nghỉ'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
