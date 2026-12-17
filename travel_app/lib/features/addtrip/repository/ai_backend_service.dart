import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/constants/api_constants.dart';

// Đảm bảo import đúng đường dẫn các file model của bạn
import 'package:travel_app/features/addtrip/models/travel_gemini_response.dart';
import 'package:travel_app/features/addtrip/models/trip_plan_request.dart';
// import 'đường_dẫn_tới_file/chat_message_model.dart'; // Mở comment nếu cần dùng ChatMessageModel

part 'ai_backend_service.g.dart';

@riverpod
AiBackendService aiBackendService(Ref ref) {
  return AiBackendService();
}

class AiChatResponse {
  final String reply;
  final List<Map<String, dynamic>> places;
  final List<Map<String, dynamic>> accommodations;
  final List<Map<String, dynamic>> hotelSearchLinks;
  final String? hotelSearchUrl;
  final String? availabilityNote;

  const AiChatResponse({
    required this.reply,
    this.places = const [],
    this.accommodations = const [],
    this.hotelSearchLinks = const [],
    this.hotelSearchUrl,
    this.availabilityNote,
  });

  factory AiChatResponse.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> readCards(String key) {
      final values = json[key];
      if (values is! List) return const [];
      return values
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    return AiChatResponse(
      reply: json['reply'] as String? ?? '',
      places: readCards('places'),
      accommodations: readCards('accommodations'),
      hotelSearchLinks: readCards('hotelSearchLinks'),
      hotelSearchUrl: json['hotelSearchUrl'] as String?,
      availabilityNote: json['availabilityNote'] as String?,
    );
  }
}

class AiBackendException implements Exception {
  final String message;

  const AiBackendException(this.message);

  @override
  String toString() => message;
}

class AiBackendService {
  // Địa chỉ kết nối tới Server Python
  // Chú ý: 10.0.2.2 là localhost dành cho Máy ảo Android (Android Emulator)
  // Nếu bạn chạy trên thiết bị thật (cắm cáp) hãy đổi thành IP LAN của máy tính (VD: 192.168.1.x)
  static String get baseUrl => ApiConstants.activeBaseUrl;

  /// ==========================================
  /// 1. GỌI API LẬP LỊCH TRÌNH TỪ BACKEND
  /// ==========================================
  Future<TravelGeminiResponse> getTripPlan(TripPlanRequest request) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/generate'),
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            // Chuyển object Dart thành JSON để gửi đi
            body: jsonEncode(request.toMap()),
          )
          .timeout(const Duration(seconds: 120));

      if (response.statusCode == 200) {
        // Đọc dữ liệu JSON Server trả về (Giải mã UTF-8 để không lỗi tiếng Việt)
        final Map<String, dynamic> decodedResponse = jsonDecode(
          utf8.decode(response.bodyBytes),
        );

        // Kiểm tra format StandardResponse từ Server Python
        if (decodedResponse['status'] == 'success') {
          // Trích xuất phần dữ liệu cốt lõi
          final Map<String, dynamic> data = decodedResponse['data'];

          // In ra để kiểm tra (rất hữu ích khi nhận Mock Data)
          debugPrint("📥 Dữ liệu nhận từ Python: $data");

          // Parse JSON vào Model có sẵn của bạn
          // Tạm thời để trong khối try/catch phòng trường hợp Mock Data chưa khớp hẳn model
          try {
            return TravelGeminiResponse.fromJson(data);
          } catch (parseError) {
            throw Exception(
              'Đã nhận được Data từ Server nhưng lỗi parse: $parseError\nData: $data',
            );
          }
        } else {
          throw Exception('Lỗi từ Server: ${decodedResponse['message']}');
        }
      } else {
        throw Exception('Lỗi kết nối HTTP: Mã ${response.statusCode}');
      }
    } on TimeoutException {
      throw Exception(
        'Yêu cầu quá hạn (Timeout). AI Server đang bận hoặc phản hồi quá lâu. Vui lòng thử lại.',
      );
    } catch (e) {
      debugPrint("--- LỖI KẾT NỐI API SERVER ---");
      debugPrint(e.toString());
      rethrow;
    }
  }

  Future<Map<String, dynamic>> adjustItinerary({
    required String destination,
    required DateTime date,
    required int dayNumber,
    required String currentTime,
    required String reason,
    required String details,
    required List<Map<String, dynamic>> activities,
    required List<int> completedActivityIndexes,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/adjust-itinerary'),
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              'destination': destination,
              'date': DateFormat('yyyy-MM-dd').format(date),
              'dayNumber': dayNumber,
              'currentTime': currentTime,
              'reason': reason,
              'details': details,
              'activities': activities,
              'completedActivityIndexes': completedActivityIndexes,
            }),
          )
          .timeout(const Duration(seconds: 90));

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200 && decoded['status'] == 'success') {
        final data = decoded['data'];
        if (data is Map<String, dynamic> &&
            data['summary'] is String &&
            data['activities'] is List) {
          return data;
        }
        throw const FormatException(
          'Itinerary adjustment response has an invalid shape.',
        );
      }

      final detail = decoded is Map<String, dynamic>
          ? decoded['detail'] ?? decoded['message']
          : null;
      throw Exception(
        detail?.toString() ?? 'Lỗi kết nối HTTP: Mã ${response.statusCode}',
      );
    } on TimeoutException {
      throw Exception('AI phản hồi quá lâu. Vui lòng thử lại sau.');
    } catch (e) {
      debugPrint('--- LỖI ĐIỀU CHỈNH LỊCH TRÌNH ---');
      debugPrint(e.toString());
      rethrow;
    }
  }

  /// ==========================================
  /// 2. GỌI API TRỢ LÝ ẢO (CHATBOT) TỪ BACKEND
  /// ==========================================
  Future<AiChatResponse> getChatResponse({
    required String message,
    required Map<String, dynamic> tripContext,
    required List<Map<String, dynamic>>
    history, // Truyền danh sách tin nhắn cũ đã toMap()
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/chat'),
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              'message': message,
              'tripContext': tripContext,
              'history': history, // Gửi kèm lịch sử để Server lo việc ghi nhớ
            }),
          )
          .timeout(const Duration(seconds: 90));

      if (response.statusCode == 200) {
        final Map<String, dynamic> decodedResponse = jsonDecode(
          utf8.decode(response.bodyBytes),
        );

        if (decodedResponse['status'] == 'success') {
          final data = decodedResponse['data'];
          if (data is! Map<String, dynamic>) {
            throw const FormatException('Chat response data is not an object.');
          }
          return AiChatResponse.fromJson(data);
        } else {
          throw AiBackendException(
            'Lỗi từ máy chủ: ${decodedResponse['message'] ?? 'không rõ nguyên nhân'}.',
          );
        }
      } else {
        throw AiBackendException(
          'Máy chủ trả lỗi HTTP ${response.statusCode}: '
          '${_chatHttpErrorMessage(response)}',
        );
      }
    } on TimeoutException {
      throw const AiBackendException(
        'AI phản hồi quá lâu. Vui lòng thử lại sau.',
      );
    } on AiBackendException {
      rethrow;
    } catch (e) {
      debugPrint("--- LỖI KẾT NỐI CHAT API ---");
      debugPrint(e.toString());
      throw AiBackendException(
        'Không kết nối được với AI backend (${e.runtimeType}).',
      );
    }
  }

  String _chatHttpErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'] ?? decoded['message'];
        if (detail is String && detail.trim().isNotEmpty) {
          return detail.trim();
        }
      }
    } on FormatException {
      return 'Phản hồi lỗi không đúng định dạng.';
    }
    return 'Không có thông tin lỗi chi tiết.';
  }
}
