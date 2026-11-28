import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:travel_app/core/extensions/context_theme.dart';
import 'package:travel_app/features/addtrip/models/travel_gemini_response.dart';
import 'package:url_launcher/url_launcher.dart';

class TimelineActivityCard extends ConsumerWidget {
  final Activity activity;
  final String? destination;
  final String? progressStatus;
  final ValueChanged<String?>? onProgressChanged;

  const TimelineActivityCard({
    super.key,
    required this.activity,
    this.destination,
    this.progressStatus,
    this.onProgressChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.colors;
    final hasLocalId =
        activity.destinationId != null && activity.destinationId!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withAlpha(20),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: cs.primary.withAlpha(30), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _handleTap(context),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activity.title,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activity.description,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: cs.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        if (activity.reasoning != null &&
                            activity.reasoning!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _buildReasoningBadge(
                            context,
                            activity.type,
                            activity.reasoning!,
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(
                              hasLocalId
                                  ? Icons.info_outline
                                  : Icons.map_outlined,
                              size: 14,
                              color: cs.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              hasLocalId
                                  ? "Xem chi tiết địa điểm"
                                  : "Xem trên bản đồ",
                              style: GoogleFonts.beVietnamPro(
                                fontSize: 12,
                                color: cs.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if (onProgressChanged != null) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              ChoiceChip(
                                avatar: const Icon(
                                  Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: const Text('Đã đến'),
                                selected: progressStatus == 'visited',
                                onSelected: (selected) => onProgressChanged!(
                                  selected ? 'visited' : null,
                                ),
                              ),
                              ChoiceChip(
                                avatar: const Icon(Icons.skip_next, size: 18),
                                label: const Text('Bỏ qua'),
                                selected: progressStatus == 'skipped',
                                onSelected: (selected) => onProgressChanged!(
                                  selected ? 'skipped' : null,
                                ),
                              ),
                            ],
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => _openDirections(context),
                              icon: const Icon(Icons.directions, size: 18),
                              label: const Text('Chỉ đường'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: cs.primary.withAlpha(150),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleTap(BuildContext context) async {
    await _openGoogleMaps(context);
  }

  Future<void> _openDirections(BuildContext context) async {
    final latitude = activity.latitude;
    final longitude = activity.longitude;
    final hasCoordinates = latitude != null && longitude != null;
    final destinationQuery = hasCoordinates
        ? '$latitude,$longitude'
        : _extractPlaceName(activity.title);
    final destinationWithContext =
        hasCoordinates || destination == null || destination!.isEmpty
        ? destinationQuery
        : '$destinationQuery, $destination';
    final query = Uri.encodeComponent(destinationWithContext);
    final directionsUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$query',
    );

    try {
      final opened = await launchUrl(
        directionsUrl,
        mode: LaunchMode.externalApplication,
      );
      if (opened) return;
    } catch (error) {
      debugPrint('Error launching directions URL: $error');
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể mở ứng dụng bản đồ')),
      );
    }
  }

  static const _actionPrefixes = [
    'tham quan',
    'thăm quan',
    'khám phá',
    'check-in',
    'check in',
    'ghé thăm',
    'thưởng thức',
    'trải nghiệm',
    'tham gia',
    'tắm biển',
    'đi bộ',
    'dạo chơi',
    'ăn sáng',
    'ăn trưa',
    'ăn tối',
    'ăn đêm',
    'bữa sáng',
    'bữa trưa',
    'bữa tối',
    'thăm',
    'ghé',
    'ngắm',
    'dạo',
  ];

  /// Lấy tên quán/địa điểm từ title, bỏ hành động kiểu "Bữa sáng tại", "Tham quan".
  String _extractPlaceName(String rawTitle) {
    var title = rawTitle
        .replaceAll(
          RegExp(
            r'[\p{Extended_Pictographic}\p{Emoji_Presentation}\uFE0F\u200D]',
            unicode: true,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (title.isEmpty) return title;

    final lower = title.toLowerCase();

    int atIndex = lower.indexOf(' tại ');
    if (atIndex < 0) atIndex = lower.indexOf(' ở ');
    if (atIndex >= 0) {
      final after = title
          .substring(atIndex)
          .replaceFirst(RegExp(r'^\s+(tại|ở)\s+', caseSensitive: false), '');
      if (after.trim().length >= 3) {
        title = after.trim();
      }
    } else {
      for (final prefix in _actionPrefixes) {
        if (lower == prefix) {
          return title;
        }
        if (lower.startsWith('$prefix ')) {
          title = title.substring(prefix.length).trim();
          break;
        }
      }
    }

    return title.split(RegExp(r'\s+[-–—]\s+')).first.trim();
  }

  Future<void> _openGoogleMaps(BuildContext context) async {
    var searchTitle = _extractPlaceName(activity.title);

    if (destination != null && destination!.isNotEmpty) {
      final destLower = destination!.toLowerCase();
      if (!searchTitle.toLowerCase().contains(destLower)) {
        searchTitle = "$searchTitle, $destination";
      }
    }

    debugPrint('MAPS SEARCH: "$searchTitle" (raw title: "${activity.title}")');
    final query = Uri.encodeComponent(searchTitle);
    final webUrl = Uri.parse(
      "https://www.google.com/maps/search/?api=1&query=$query",
    );
    final geoUrl = Uri.parse("geo:0,0?q=$query");

    try {
      final opened = await launchUrl(
        webUrl,
        mode: LaunchMode.externalApplication,
      );
      if (opened) return;
    } catch (e) {
      debugPrint("Error launching Google Maps web URL: $e");
    }

    try {
      await launchUrl(geoUrl, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint("Error launching geo intent: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Không thể mở Google Maps")),
        );
      }
    }
  }

  Widget _buildReasoningBadge(
    BuildContext context,
    String? type,
    String reasoning,
  ) {
    Color badgeColor;
    IconData badgeIcon;

    switch (type?.toLowerCase()) {
      case 'indoor':
        badgeColor = Colors.blue;
        badgeIcon = Icons.beach_access; // Dùng làm biểu tượng che mưa/nắng
        break;
      case 'outdoor':
        badgeColor = Colors.green;
        badgeIcon = Icons.park;
        break;
      case 'event':
        badgeColor = Colors.purple;
        badgeIcon = Icons.celebration;
        break;
      default:
        badgeColor = Colors.orange;
        badgeIcon = Icons.auto_awesome; // Icon AI/Idea mặc định
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: badgeColor.withAlpha(20),
        border: Border.all(color: badgeColor.withAlpha(40)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(badgeIcon, size: 14, color: badgeColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              reasoning,
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                color: badgeColor.withAlpha(220),
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
