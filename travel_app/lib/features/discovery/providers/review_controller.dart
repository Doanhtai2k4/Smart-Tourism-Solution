import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:travel_app/core/services/review_service.dart';
import '../../auth/provider/auth_providers.dart';

part 'review_controller.g.dart';

final reviewEligibilityProvider = FutureProvider.family<String?, String>((
  ref,
  destinationId,
) async {
  if (ref.watch(userInfoProvider) == null) return null;
  return ReviewService().findEligibleVisitedTripId(destinationId);
});

/// State object for the Review Form in DiscoveryDetailPage
class ReviewFormState {
  final double rating;
  final String comment;
  final bool isSubmitting;
  final bool isUpdate;
  final String? moderationStatus;
  final bool isLocked;

  const ReviewFormState({
    this.rating = 0.0,
    this.comment = '',
    this.isSubmitting = false,
    this.isUpdate = false,
    this.moderationStatus,
    this.isLocked = false,
  });

  ReviewFormState copyWith({
    double? rating,
    String? comment,
    bool? isSubmitting,
    bool? isUpdate,
    String? moderationStatus,
    bool? isLocked,
  }) {
    return ReviewFormState(
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isUpdate: isUpdate ?? this.isUpdate,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}

@riverpod
class ReviewController extends _$ReviewController {
  ReviewService get _reviewService => ReviewService();

  @override
  FutureOr<ReviewFormState> build(String destinationId) async {
    final existingReview = await _reviewService.getUserReview(destinationId);
    if (existingReview != null) {
      final isLocked = existingReview['isLocked'] == true;
      return ReviewFormState(
        rating: (existingReview['rating'] as num?)?.toDouble() ?? 0.0,
        comment: existingReview['comment'] as String? ?? '',
        isUpdate: true,
        moderationStatus: existingReview['status'] as String? ?? 'approved',
        isLocked: isLocked,
      );
    }

    return const ReviewFormState();
  }

  /// Updates the rating in the local state
  void updateRating(double rating) {
    state = AsyncData(state.value!.copyWith(rating: rating));
  }

  /// Updates the comment in the local state
  void updateComment(String comment) {
    state = AsyncData(state.value!.copyWith(comment: comment));
  }

  /// Submits or updates the review in Firestore
  Future<void> submitReview({
    required Function(String) onSuccess,
    required Function(String) onError,
    String? tripId,
  }) async {
    final currentState = state.value!;
    if (currentState.rating == 0 || currentState.isLocked) return;

    state = AsyncData(currentState.copyWith(isSubmitting: true));

    try {
      // Fetch current user's profile name/photo from userInfoProvider (Firestore-backed)
      final userProfile = ref.read(userInfoProvider);

      await _reviewService.submitOrUpdateReview(
        destinationId: destinationId, // destinationId is from build parameter
        tripId: tripId,
        rating: currentState.rating,
        comment: currentState.comment,
        userName: userProfile?.name,
        userPhoto: userProfile?.profilePic,
      );

      state = AsyncData(
        currentState.copyWith(
          isSubmitting: false,
          isUpdate: true,
          moderationStatus: 'pending',
          isLocked: false,
        ),
      );

      onSuccess('Đã gửi đánh giá, đang chờ quản trị viên duyệt.');
    } catch (e) {
      state = AsyncData(currentState.copyWith(isSubmitting: false));
      onError(e.toString().replaceAll('Exception: ', ''));
    }
  }
}

@riverpod
Stream<List<Map<String, dynamic>>> destinationReviews(
  Ref ref,
  String destinationId,
) {
  final reviewService = ReviewService();
  return reviewService.getDestinationReviews(destinationId);
}
