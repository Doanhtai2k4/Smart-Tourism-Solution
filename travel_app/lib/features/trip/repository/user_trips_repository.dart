import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:travel_app/features/addtrip/models/trip_plan_request.dart';
import 'package:travel_app/features/addtrip/models/travel_gemini_response.dart';
import 'package:travel_app/features/auth/provider/auth_providers.dart';

import 'package:travel_app/core/constants/firebase_constant.dart';
import '../../../core/enums/trip_filter.dart';
import '../../../core/enums/trip_status.dart';
import '../../../core/failure.dart';
import '../../../shared/models/travel_db_model.dart';
import '../../addtrip/repository/ai_backend_service.dart';
import '../../addtrip/repository/image_service.dart';
import '../../addtrip/mapper/travel_model_mapper.dart';
part 'user_trips_repository.g.dart';

@riverpod
UserTripsRepository userTripsRepository(Ref ref) {
  return UserTripsRepository(
    firestore: ref.read(firebaseFirestoreProvider),
    apiService: ref.read(aiBackendServiceProvider),
    imageService: ref.read(imageServiceProvider),
  );
}

class UserTripsRepository {
  final FirebaseFirestore _firestore;
  final AiBackendService _apiService;
  final ImageService _imageService;

  UserTripsRepository({
    required FirebaseFirestore firestore,
    required AiBackendService apiService,
    required ImageService imageService,
  }) : _firestore = firestore,
       _apiService = apiService,
       _imageService = imageService;

  CollectionReference<Map<String, dynamic>> get _trips =>
      _firestore.collection(FirebaseConstant.trips);

  Future<void> replaceAiTripContent({
    required String travelId,
    required TripPlanRequest request,
    required String language,
  }) async {
    // Gọi API của Python Backend thay vì SDK Gemini cũ
    final aiTrip = await _apiService.getTripPlan(request);

    // Map đầy đủ các trường của request mới vào model
    final initialTrip = TravelDbMapper.fromGemini(
      ai: aiTrip,
      userId: request.userId ?? '',
      travelId: travelId,
      language: language,
      request: request,
    );

    final tripData = initialTrip.toMap();

    // Remove fields that should NOT be overwritten to protect group members and metadata
    tripData.remove('trip_id');
    tripData.remove('userId');
    tripData.remove('share_code');
    tripData.remove('shareCode');
    tripData.remove('member_ids');
    tripData.remove('memberIds');
    tripData.remove('createdAt');

    // Resolve new images from the new destination/keywords
    final initialImages = (aiTrip.images.isNotEmpty)
        ? aiTrip.images
        : [
            aiTrip.destination,
            '${aiTrip.destination} landscape',
            '${aiTrip.destination} travel',
          ];

    final imageUrls = await _imageService.fetchImages(initialImages);
    tripData['images'] = imageUrls;

    final updatedTripJson = {
      ...tripData,
      'language': language,
      'generatedByAi': true,
      'updatedAt': Timestamp.now(),
      'activityProgress': <String, String>{},
    };

    await _trips.doc(travelId).update(updatedTripJson);
  }

  Future<List<TravelDbModel>> searchDestinations(String query) async {
    try {
      if (query.isEmpty) return [];

      final lowerQuery = query.toLowerCase();

      // Kết hợp tìm kiếm theo destination name (prefix search)
      // Lưu ý: Firestore không hỗ trợ OR giữa các field dễ dàng,
      // nên ta ưu tiên tìm theo tên trước.
      final snapshot = await _trips
          .where('destinationLowerCase', isGreaterThanOrEqualTo: lowerQuery)
          .where(
            'destinationLowerCase',
            isLessThanOrEqualTo: '$lowerQuery\uf8ff',
          )
          .limit(20)
          .get();

      final results = snapshot.docs
          .map((doc) => _tripFromDocument(doc))
          .toList();

      // Nếu không có kết quả theo tên, thử tìm theo tags (fallback)
      if (results.isEmpty) {
        final tagsSnapshot = await _trips
            .where('tags', arrayContains: lowerQuery)
            .limit(20)
            .get();
        return tagsSnapshot.docs.map((doc) => _tripFromDocument(doc)).toList();
      }

      return results;
    } catch (e) {
      debugPrint('Error searching destinations: $e');
      rethrow;
    }
  }

  Stream<List<TravelDbModel>> getUserTrips(String userId) {
    return _trips.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      final trips = snapshot.docs.map(_tripFromDocument).toList();
      trips.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return trips;
    });
  }

  Stream<List<TravelDbModel>> getJoinedTrips(String userId) {
    return _trips
        .where(
          Filter.or(
            Filter('member_ids', arrayContains: userId),
            Filter('memberIds', arrayContains: userId),
          ),
        )
        .snapshots()
        .map((s) {
          // Lọc bỏ những chuyến đi mà mình là chủ sở hữu (vì Filter.or lấy cả hai)
          final allJoined = s.docs.map(_tripFromDocument).toList();
          return allJoined.where((trip) => trip.userId != userId).toList();
        });
  }

  Future<void> leaveTrip(String travelId, String userId) async {
    await _trips.doc(travelId).update({
      'member_ids': FieldValue.arrayRemove([userId]),
      'memberIds': FieldValue.arrayRemove([userId]),
    });
  }

  Stream<List<TravelDbModel>> getUserTripsByFilter({
    required String userId,
    required TripFilter filter,
  }) {
    Query<Map<String, dynamic>> query = _trips.where(
      'userId',
      isEqualTo: userId,
    );

    final now = DateTime.now();

    switch (filter) {
      case TripFilter.all:
        // Không lọc theo status, hiển thị tất cả trips của user
        break;

      case TripFilter.favorite:
        query = query.where('isFavorite', isEqualTo: true);
        break;

      case TripFilter.thisMonth:
        query = query.where(
          'visitedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(
            DateTime(now.year, now.month, 1),
          ),
        );
        break;

      case TripFilter.lastMonth:
        query = query
            .where(
              'visitedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(
                DateTime(now.year, now.month - 1, 1),
              ),
            )
            .where(
              'visitedAt',
              isLessThanOrEqualTo: Timestamp.fromDate(
                DateTime(now.year, now.month, 0),
              ),
            );
        break;
    }

    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(_tripFromDocument).toList());
  }

  Future<Either<Failure, TravelDbModel>> getTripById(String travelId) async {
    final doc = await _trips.doc(travelId).get();
    if (!doc.exists) {
      return Left(Failure('Không tìm thấy chuyến đi'));
    }
    return Right(_tripFromDocument(doc));
  }

  TravelDbModel _tripFromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    return TravelDbModel.fromJson({
      ...data,
      'travelId': data['travelId'] ?? document.id,
    });
  }

  Future<void> deleteTrip(String travelId) {
    return _trips.doc(travelId).delete();
  }

  Future<void> updateStatus(String travelId, TripStatus status) {
    return _trips.doc(travelId).update({
      'status': status.name,
      if (status == TripStatus.visited) ...{
        'visitedAt': Timestamp.now(),
        'isVisited': true,
      },
    });
  }

  Future<void> toggleFavorite(String travelId, bool isFavorite) {
    return _trips.doc(travelId).update({'isFavorite': isFavorite});
  }

  Future<void> updateActivityProgress({
    required String travelId,
    required int dayIndex,
    required int activityIndex,
    required String? status,
  }) {
    if (dayIndex < 0 || activityIndex < 0) {
      throw ArgumentError('Day and activity indexes must not be negative.');
    }
    if (status != null && status != 'visited' && status != 'skipped') {
      throw ArgumentError.value(
        status,
        'status',
        'Unsupported activity status.',
      );
    }

    final progressKey =
        'activityProgress.day_${dayIndex}_activity_$activityIndex';
    return _trips.doc(travelId).update({
      progressKey: status ?? FieldValue.delete(),
    });
  }

  Future<void> applyItineraryAdjustment({
    required String travelId,
    required int dayIndex,
    required List<Map<String, dynamic>> expectedActivities,
    required List<Map<String, dynamic>> adjustedActivities,
  }) async {
    final tripRef = _trips.doc(travelId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(tripRef);
      if (!snapshot.exists) {
        throw StateError('Không tìm thấy chuyến đi để lưu lịch trình.');
      }

      final data = snapshot.data()!;
      final latestTrip = TravelDbModel.fromJson({
        ...data,
        'travelId': data['travelId'] ?? snapshot.id,
      });
      if (dayIndex < 0 || dayIndex >= latestTrip.dailyPlan.length) {
        throw ArgumentError.value(dayIndex, 'dayIndex', 'Ngày không hợp lệ.');
      }

      final oldDay = latestTrip.dailyPlan[dayIndex];
      if (expectedActivities.length != oldDay.activities.length ||
          List.generate(
            oldDay.activities.length,
            (index) => !_sameActivity(
              oldDay.activities[index],
              expectedActivities[index],
            ),
          ).any((hasChanged) => hasChanged)) {
        throw StateError(
          'Lịch trình đã được thay đổi. Vui lòng tạo phương án mới.',
        );
      }

      final rawProgress = data['activityProgress'];
      final progress = rawProgress is Map
          ? Map<String, dynamic>.from(rawProgress)
          : <String, dynamic>{};
      final dayProgressPrefix = 'day_${dayIndex}_activity_';

      final completedIndexes = <int>[];
      for (var index = 0; index < oldDay.activities.length; index++) {
        final status = progress['$dayProgressPrefix$index'];
        if (status == 'visited' || status == 'skipped') {
          completedIndexes.add(index);
        }
      }
      final completedSet = completedIndexes.toSet();
      final remainingIndexes = {
        for (var index = 0; index < oldDay.activities.length; index++)
          if (!completedSet.contains(index)) index,
      };

      final seenIndexes = <int>{};
      final proposedActivities =
          <({int sourceIndex, Activity activity, String? status})>[];
      for (final item in adjustedActivities) {
        final sourceIndex = item['sourceIndex'];
        final action = item['action'];
        final time = item['time'];
        if (sourceIndex is! int ||
            !remainingIndexes.contains(sourceIndex) ||
            !seenIndexes.add(sourceIndex) ||
            (action != 'keep' && action != 'skip') ||
            time is! String ||
            !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(time)) {
          throw const FormatException('Phương án điều chỉnh không hợp lệ.');
        }

        final original = oldDay.activities[sourceIndex];
        final reason = item['reason']?.toString().trim() ?? '';
        final reasoning = [
          if (original.reasoning?.trim().isNotEmpty == true)
            original.reasoning!.trim(),
          if (reason.isNotEmpty) 'Điều chỉnh: $reason',
        ].join('\n');
        proposedActivities.add((
          sourceIndex: sourceIndex,
          activity: Activity(
            time: time,
            title: original.title,
            destinationId: original.destinationId,
            description: original.description,
            type: original.type,
            reasoning: reasoning.isEmpty ? null : reasoning,
            latitude: original.latitude,
            longitude: original.longitude,
          ),
          status: action == 'skip' ? 'skipped' : null,
        ));
      }
      if (seenIndexes.length != remainingIndexes.length ||
          !seenIndexes.containsAll(remainingIndexes)) {
        throw const FormatException(
          'Phương án không bao gồm đầy đủ hoạt động chưa hoàn thành.',
        );
      }

      final updatedActivities = <Activity>[];
      final updatedProgress = <String, dynamic>{
        for (final entry in progress.entries)
          if (!entry.key.startsWith(dayProgressPrefix)) entry.key: entry.value,
      };
      for (final oldIndex in completedIndexes) {
        final newIndex = updatedActivities.length;
        updatedActivities.add(oldDay.activities[oldIndex]);
        updatedProgress['$dayProgressPrefix$newIndex'] =
            progress['$dayProgressPrefix$oldIndex'];
      }
      for (final proposal in proposedActivities) {
        final newIndex = updatedActivities.length;
        updatedActivities.add(proposal.activity);
        if (proposal.status != null) {
          updatedProgress['$dayProgressPrefix$newIndex'] = proposal.status;
        }
      }

      final updatedDays = [...latestTrip.dailyPlan];
      updatedDays[dayIndex] = DayPlan(
        day: oldDay.day,
        date: oldDay.date,
        activities: updatedActivities,
      );
      final serializedDays = <Map<String, dynamic>>[];
      for (final DayPlan day in updatedDays) {
        final serializedActivities = <Map<String, dynamic>>[];
        for (final Activity activity in day.activities) {
          serializedActivities.add(_activityToMap(activity));
        }
        serializedDays.add({
          'day': day.day,
          'date': Timestamp.fromDate(day.date),
          'activities': serializedActivities,
        });
      }

      transaction.update(tripRef, {
        'dailyPlan': serializedDays,
        'activityProgress': updatedProgress,
        'updatedAt': Timestamp.now(),
      });
    });
  }
}

Map<String, dynamic> _activityToMap(Activity activity) => {
  'time': activity.time,
  'title': activity.title,
  'destinationId': activity.destinationId,
  'description': activity.description,
  if (activity.type != null) 'type': activity.type,
  if (activity.reasoning != null) 'reasoning': activity.reasoning,
  if (activity.latitude != null) 'latitude': activity.latitude,
  if (activity.longitude != null) 'longitude': activity.longitude,
};

bool _sameActivity(Activity activity, Map<String, dynamic> expected) {
  return activity.time == expected['time'] &&
      activity.title == expected['title'] &&
      activity.destinationId == expected['destinationId'] &&
      activity.description == expected['description'] &&
      activity.type == expected['type'] &&
      activity.reasoning == expected['reasoning'] &&
      activity.latitude == expected['latitude'] &&
      activity.longitude == expected['longitude'];
}
