import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Handles verified destination-review submissions and published reviews.
class ReviewService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ReviewService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  Future<String?> findDestinationIdForTrip(String tripId) async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final tripSnapshot = await _firestore.collection('trips').doc(tripId).get();
    final trip = tripSnapshot.data();
    if (trip == null || !_isTripParticipant(trip, user.uid)) return null;
    if (trip['isVisited'] != true && trip['status'] != 'visited') return null;

    final destinationName =
        (trip['destinationLowerCase'] as String? ??
                trip['destination'] as String? ??
                '')
            .trim()
            .toLowerCase();
    if (destinationName.isEmpty) return null;

    final byNormalizedName = await _firestore
        .collection('destinations')
        .where('nameLowerCase', isEqualTo: destinationName)
        .limit(1)
        .get();
    if (byNormalizedName.docs.isNotEmpty) {
      return byNormalizedName.docs.first.id;
    }

    final tripDestination = (trip['destination'] as String? ?? '').trim();
    if (tripDestination.isEmpty) return null;

    final byName = await _firestore
        .collection('destinations')
        .where('name', isEqualTo: tripDestination)
        .limit(1)
        .get();
    return byName.docs.isEmpty ? null : byName.docs.first.id;
  }

  Future<String?> findEligibleVisitedTripId(String destinationId) async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final destinationSnapshot = await _firestore
        .collection('destinations')
        .doc(destinationId)
        .get();
    final destination = destinationSnapshot.data();
    if (destination == null) return null;

    final destinationName =
        (destination['nameLowerCase'] as String? ??
                destination['name'] as String? ??
                '')
            .trim()
            .toLowerCase();
    if (destinationName.isEmpty) return null;

    final trips = _firestore.collection('trips');
    final ownedTrips = await trips.where('userId', isEqualTo: user.uid).get();
    final ownedTripId = _findMatchingVisitedTrip(
      ownedTrips.docs,
      destinationName,
    );
    if (ownedTripId != null) return ownedTripId;

    final joinedTrips = await trips
        .where(
          Filter.or(
            Filter('member_ids', arrayContains: user.uid),
            Filter('memberIds', arrayContains: user.uid),
          ),
        )
        .get();
    return _findMatchingVisitedTrip(joinedTrips.docs, destinationName);
  }

  String? _findMatchingVisitedTrip(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> trips,
    String destinationName,
  ) {
    for (final trip in trips) {
      final data = trip.data();
      if (_matchesVisitedDestination(data, destinationName)) return trip.id;
    }
    return null;
  }

  bool _matchesVisitedDestination(
    Map<String, dynamic> trip,
    String destinationName,
  ) {
    final isVisited = trip['isVisited'] == true || trip['status'] == 'visited';
    final tripDestination =
        (trip['destinationLowerCase'] as String? ??
                trip['destination'] as String? ??
                '')
            .trim()
            .toLowerCase();
    return isVisited && tripDestination == destinationName;
  }

  bool _isTripParticipant(Map<String, dynamic> trip, String userId) {
    final legacyMemberIds = trip['member_ids'];
    final memberIds = trip['memberIds'];
    return trip['userId'] == userId ||
        (legacyMemberIds is List && legacyMemberIds.contains(userId)) ||
        (memberIds is List && memberIds.contains(userId));
  }

  Future<bool> _isEligibleVisitedTrip(
    String tripId,
    String destinationId,
  ) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final tripSnapshot = await _firestore.collection('trips').doc(tripId).get();
    final trip = tripSnapshot.data();
    if (trip == null ||
        !_isTripParticipant(trip, user.uid) ||
        (trip['isVisited'] != true && trip['status'] != 'visited')) {
      return false;
    }

    final destinationSnapshot = await _firestore
        .collection('destinations')
        .doc(destinationId)
        .get();
    final destination = destinationSnapshot.data();
    if (destination == null) return false;

    final destinationName =
        (destination['nameLowerCase'] as String? ??
                destination['name'] as String? ??
                '')
            .trim()
            .toLowerCase();
    return destinationName.isNotEmpty &&
        _matchesVisitedDestination(trip, destinationName);
  }

  Future<void> submitOrUpdateReview({
    required String destinationId,
    required double rating,
    required String comment,
    String? tripId,
    String? userName,
    String? userPhoto,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Vui lòng đăng nhập để thực hiện đánh giá.');
    }
    if (rating < 1 || rating > 5 || comment.length > 1000) {
      throw Exception('Điểm đánh giá hoặc nội dung nhận xét không hợp lệ.');
    }

    final eligibleTripId =
        tripId ?? await findEligibleVisitedTripId(destinationId);
    if (eligibleTripId == null) {
      throw Exception(
        'Chỉ người có chuyến đi đã hoàn thành đến địa điểm này mới được đánh giá.',
      );
    }
    if (tripId != null &&
        !await _isEligibleVisitedTrip(tripId, destinationId)) {
      throw Exception(
        'Chỉ người tham gia chuyến đi đã hoàn thành mới được đánh giá.',
      );
    }

    final submissionId = '${destinationId}_${user.uid}';
    final submissionRef = _firestore
        .collection('destination_review_submissions')
        .doc(submissionId);
    final existingSubmission = await submissionRef.get();
    if (existingSubmission.data()?['isLocked'] == true) {
      throw Exception(
        'Đánh giá này đã bị quản trị viên khóa, không thể chỉnh sửa.',
      );
    }

    await submissionRef.set({
      'destinationId': destinationId,
      'destinationName': await _getDestinationName(destinationId),
      'tripId': eligibleTripId,
      'userId': user.uid,
      'userName': userName ?? user.displayName ?? 'Người dùng ẩn danh',
      'userPhoto': userPhoto ?? user.photoURL ?? '',
      'rating': rating,
      'comment': comment.trim(),
      'status': 'pending',
      'submittedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'moderatedAt': FieldValue.delete(),
      'moderatedBy': FieldValue.delete(),
      'moderationNote': FieldValue.delete(),
    }, SetOptions(merge: true));
  }

  Future<String> _getDestinationName(String destinationId) async {
    final snapshot = await _firestore
        .collection('destinations')
        .doc(destinationId)
        .get();
    final name = snapshot.data()?['name'] as String?;
    if (name == null || name.trim().isEmpty) {
      throw Exception('Không tìm thấy địa điểm để đánh giá.');
    }
    return name;
  }

  Stream<List<Map<String, dynamic>>> getDestinationReviews(
    String destinationId,
  ) {
    return _firestore
        .collection('destinations')
        .doc(destinationId)
        .collection('reviews')
        .snapshots()
        .map((snapshot) {
          final reviews = snapshot.docs
              .where((doc) => doc.data()['status'] == 'approved')
              .map((doc) => {...doc.data(), 'id': doc.id})
              .toList();
          reviews.sort((a, b) {
            final aTime = _reviewDate(a);
            final bTime = _reviewDate(b);
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });
          return reviews;
        });
  }

  Future<Map<String, dynamic>?> getUserReview(String destinationId) async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      final submissionSnapshot = await _firestore
          .collection('destination_review_submissions')
          .doc('${destinationId}_${user.uid}')
          .get();
      if (submissionSnapshot.exists) {
        return submissionSnapshot.data();
      }

      final publicReview = await _firestore
          .collection('destinations')
          .doc(destinationId)
          .collection('reviews')
          .doc(user.uid)
          .get();
      final review = publicReview.data();
      return review?['status'] == 'approved' ? review : null;
    } on FirebaseException catch (error) {
      throw Exception('Lỗi khi lấy thông tin đánh giá cũ: ${error.message}');
    }
  }

  static DateTime? _reviewDate(Map<String, dynamic> review) {
    final value =
        review['submittedAt'] ?? review['createdAt'] ?? review['updatedAt'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
