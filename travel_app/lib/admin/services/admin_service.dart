import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AdminService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AdminService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  // --- Dashboard Stats ---
  Future<Map<String, int>> getDashboardStats() async {
    try {
      final usersCount = await _firestore.collection('users').count().get();
      final tripsCount = await _firestore.collection('trips').count().get();
      final locationsCount = await _firestore
          .collection('destinations')
          .count()
          .get();

      return {
        'users': usersCount.count ?? 0,
        'trips': tripsCount.count ?? 0,
        'locations': locationsCount.count ?? 0,
      };
    } catch (e) {
      debugPrint('Error getting stats: $e');
      return {'users': 0, 'trips': 0, 'locations': 0};
    }
  }

  // --- User Management ---
  Stream<QuerySnapshot> getUsersStream() {
    return _firestore
        .collection('users')
        .orderBy('createdAt', descending: true)
        .limit(500) // Tối ưu: Chỉ lấy 500 người dùng mới nhất
        .snapshots();
  }

  Future<void> deleteUser(String uid) async {
    // Lưu ý: Firebase Auth delete cần Admin SDK ở Backend.
    // Ở đây ta chỉ xóa dữ liệu trong Firestore hoặc đánh dấu disabled.
    await _firestore.collection('users').doc(uid).update({
      'status': 'disabled',
    });
  }

  Future<List<Map<String, dynamic>>> getUserCreatedTrips(String uid) async {
    final snapshot = await _firestore
        .collection('trips')
        .where('userId', isEqualTo: uid)
        .get();
    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  Future<List<Map<String, dynamic>>> getUserJoinedTrips(String uid) async {
    final snapshot = await _firestore
        .collection('trips')
        .where('member_ids', arrayContains: uid)
        .get();
    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  Future<DocumentSnapshot> getTripById(String tripId) {
    return _firestore.collection('trips').doc(tripId).get();
  }

  // --- Trip Management ---
  Stream<QuerySnapshot> getAllTripsStream() {
    return _firestore
        .collection('trips')
        .orderBy('createdAt', descending: true)
        .limit(500) // Tối ưu: Chỉ lấy 500 chuyến đi mới nhất
        .snapshots();
  }

  Future<void> updateTrip(String tripId, Map<String, dynamic> data) async {
    await _firestore.collection('trips').doc(tripId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> softDeleteTrip(String tripId) async {
    await _firestore.collection('trips').doc(tripId).update({
      'isDeleted': true,
      'deletedAt': FieldValue.serverTimestamp(),
    });
  }

  // --- Location Management ---
  Stream<QuerySnapshot> getLocationsStream() {
    return _firestore
        .collection('destinations')
        .limit(1000) // Tối ưu: Giới hạn 1000 địa điểm
        .snapshots();
  }

  Future<void> addLocation(Map<String, dynamic> data) async {
    await _firestore.collection('destinations').add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateLocation(String id, Map<String, dynamic> data) async {
    await _firestore.collection('destinations').doc(id).update(data);
  }

  Future<void> deleteLocation(String id) async {
    await _firestore.collection('destinations').doc(id).delete();
  }

  // --- Reviews Moderation ---
  Stream<QuerySnapshot<Map<String, dynamic>>>
  getPendingDestinationReviewsStream() {
    return _firestore
        .collection('destination_review_submissions')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
  getDestinationReviewSubmissionsStream() {
    return _firestore
        .collection('destination_review_submissions')
        .orderBy('submittedAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
  getNegativeDestinationReviewsStream() {
    return _firestore
        .collection('rejected_destination_review_archive')
        .orderBy('archivedAt', descending: true)
        .snapshots();
  }

  Future<void> approveDestinationReview(String submissionId) async {
    await updateDestinationReviewModeration(
      submissionId: submissionId,
      status: 'approved',
    );
  }

  Future<void> rejectDestinationReview(
    String submissionId, {
    String? note,
  }) async {
    await updateDestinationReviewModeration(
      submissionId: submissionId,
      status: 'rejected',
      moderationNote: note,
    );
  }

  Future<void> updateDestinationReviewModeration({
    required String submissionId,
    required String status,
    bool? isLocked,
    String? moderationNote,
  }) async {
    final moderatorId = _auth.currentUser?.uid;
    if (moderatorId == null) {
      throw StateError('Cần đăng nhập bằng tài khoản quản trị.');
    }
    if (!const {'pending', 'approved', 'rejected'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Trạng thái không hợp lệ.');
    }
    if (isLocked == true && status == 'pending') {
      throw StateError(
        'Chỉ có thể khóa đánh giá sau khi đã duyệt hoặc từ chối.',
      );
    }

    final submissionRef = _firestore
        .collection('destination_review_submissions')
        .doc(submissionId);
    final archiveRef = _firestore
        .collection('rejected_destination_review_archive')
        .doc();
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(submissionRef);
      final submission = snapshot.data();
      if (submission == null) {
        throw StateError('Không tìm thấy đánh giá cần cập nhật.');
      }

      final destinationId = submission['destinationId'] as String?;
      final userId = submission['userId'] as String?;
      final rating = (submission['rating'] as num?)?.toDouble();
      if (destinationId == null || userId == null) {
        throw StateError('Dữ liệu đánh giá không hợp lệ.');
      }

      final destinationRef = _firestore
          .collection('destinations')
          .doc(destinationId);
      final publicReviewRef = destinationRef.collection('reviews').doc(userId);
      final destinationSnapshot = await transaction.get(destinationRef);
      final publicReviewSnapshot = await transaction.get(publicReviewRef);
      final destination = destinationSnapshot.data();
      final publicReview = publicReviewSnapshot.data();
      final now = FieldValue.serverTimestamp();

      if (status == 'approved') {
        if (rating == null || rating < 1 || rating > 5) {
          throw StateError('Dữ liệu đánh giá không hợp lệ.');
        }
        if (destination == null) {
          throw StateError('Không tìm thấy địa điểm của đánh giá.');
        }

        final currentCount = (destination['ratingCount'] as num?)?.toInt() ?? 0;
        final currentAverage =
            (destination['averageRating'] as num?)?.toDouble() ?? 0;
        final previousRating =
            (publicReview?['rating'] as num?)?.toDouble() ?? 0;
        final newCount = publicReviewSnapshot.exists
            ? (currentCount == 0 ? 1 : currentCount)
            : currentCount + 1;
        final newAverage = publicReviewSnapshot.exists && currentCount == 0
            ? rating
            : newCount == 0
            ? 0.0
            : ((currentAverage * currentCount - previousRating + rating) /
                      newCount)
                  .clamp(0.0, 5.0)
                  .toDouble();
        final submittedAt =
            submission['submittedAt'] ?? FieldValue.serverTimestamp();

        transaction.set(publicReviewRef, {
          'userId': userId,
          'userName': submission['userName'] ?? 'Người dùng ẩn danh',
          'userPhoto': submission['userPhoto'] ?? '',
          'rating': rating,
          'comment': submission['comment'] ?? '',
          'status': 'approved',
          'submittedAt': submittedAt,
          'createdAt': submittedAt,
          'updatedAt': now,
          'approvedAt': now,
        });
        transaction.update(destinationRef, {
          'averageRating': newAverage,
          'ratingCount': newCount,
          'updatedAt': now,
        });
      } else if (status == 'rejected' && publicReviewSnapshot.exists) {
        if (destination == null) {
          throw StateError('Không tìm thấy địa điểm của đánh giá.');
        }
        final currentCount = (destination['ratingCount'] as num?)?.toInt() ?? 0;
        final currentAverage =
            (destination['averageRating'] as num?)?.toDouble() ?? 0;
        final rejectedRating =
            (publicReview?['rating'] as num?)?.toDouble() ?? 0;
        final newCount = (currentCount - 1).clamp(0, currentCount);
        final newAverage = newCount == 0
            ? 0.0
            : ((currentAverage * currentCount - rejectedRating) / newCount)
                  .clamp(0.0, 5.0)
                  .toDouble();

        transaction.delete(publicReviewRef);
        transaction.update(destinationRef, {
          'averageRating': newAverage,
          'ratingCount': newCount,
          'updatedAt': now,
        });
      }

      transaction.update(submissionRef, {
        'status': status,
        'moderatedBy': moderatorId,
        'moderatedAt': now,
        'moderationNote': moderationNote?.trim().isNotEmpty == true
            ? moderationNote!.trim()
            : FieldValue.delete(),
        if (isLocked != null) ...{
          'isLocked': isLocked,
          'lockUpdatedAt': now,
          'lockUpdatedBy': moderatorId,
        },
      });

      if (status == 'rejected') {
        transaction.set(archiveRef, {
          ...submission,
          'status': 'rejected',
          'sourceSubmissionId': submissionId,
          'moderatedBy': moderatorId,
          'moderatedAt': now,
          'archivedAt': now,
          if (moderationNote?.trim().isNotEmpty == true)
            'moderationNote': moderationNote!.trim(),
        });
      }
    });
  }

  Future<List<Map<String, dynamic>>> getLocationReviews(
    String locationId,
  ) async {
    final snapshot = await _firestore
        .collection('destinations')
        .doc(locationId)
        .collection('reviews')
        .get();
    final reviews = snapshot.docs
        .map((doc) => {...doc.data(), 'id': doc.id})
        .toList();
    reviews.sort((a, b) {
      final aDate = _reviewDate(a);
      final bDate = _reviewDate(b);
      if (aDate == null || bDate == null) return 0;
      return bDate.compareTo(aDate);
    });
    return reviews;
  }

  Future<void> deleteReview(String locationId, String reviewId) async {
    final destinationRef = _firestore
        .collection('destinations')
        .doc(locationId);
    final reviewRef = destinationRef.collection('reviews').doc(reviewId);
    await _firestore.runTransaction((transaction) async {
      final reviewSnapshot = await transaction.get(reviewRef);
      if (!reviewSnapshot.exists) return;
      final destinationSnapshot = await transaction.get(destinationRef);
      final destination = destinationSnapshot.data();
      if (destination == null) {
        throw StateError('Không tìm thấy địa điểm của nhận xét.');
      }

      final currentCount = (destination['ratingCount'] as num?)?.toInt() ?? 0;
      final currentAverage =
          (destination['averageRating'] as num?)?.toDouble() ?? 0;
      final deletedRating =
          (reviewSnapshot.data()?['rating'] as num?)?.toDouble() ?? 0;
      final newCount = (currentCount - 1).clamp(0, currentCount);
      final newAverage = newCount == 0
          ? 0.0
          : ((currentAverage * currentCount - deletedRating) / newCount)
                .clamp(0.0, 5.0)
                .toDouble();

      transaction.delete(reviewRef);
      transaction.update(destinationRef, {
        'ratingCount': newCount,
        'averageRating': newAverage,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static DateTime? _reviewDate(Map<String, dynamic> review) {
    final value =
        review['updatedAt'] ?? review['submittedAt'] ?? review['createdAt'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  // --- Recent Activities ---
  Future<List<Map<String, dynamic>>> getRecentActivities() async {
    try {
      final activities = <Map<String, dynamic>>[];

      // 1. Lấy 3 chuyến đi mới nhất
      final trips = await _firestore
          .collection('trips')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();

      for (var doc in trips.docs) {
        activities.add({
          'type': 'trip_created',
          'title': doc.data()['destination'] ?? 'Chuyến đi mới',
          'time': doc.data()['createdAt'],
          'user': doc.data()['ownerName'] ?? 'Ẩn danh',
        });
      }

      // 2. Lấy 2 người dùng mới nhất
      final users = await _firestore
          .collection('users')
          .orderBy('createdAt', descending: true)
          .limit(2)
          .get();

      for (var doc in users.docs) {
        activities.add({
          'type': 'user_joined',
          'title': 'Đăng ký tài khoản',
          'time': doc.data()['createdAt'],
          'user': doc.data()['name'] ?? 'Thành viên mới',
        });
      }

      // Sắp xếp lại theo thời gian
      activities.sort((a, b) {
        final timeA = a['time'] as Timestamp?;
        final timeB = b['time'] as Timestamp?;
        if (timeA == null || timeB == null) return 0;
        return timeB.compareTo(timeA);
      });

      return activities;
    } catch (e) {
      debugPrint('Error in getRecentActivities: $e');
      return []; // Trả về danh sách rỗng nếu lỗi để Dashboard không bị treo
    }
  }
}
