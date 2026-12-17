import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/admin/services/admin_service.dart';
import 'package:travel_app/core/services/review_service.dart';

void main() {
  test(
    'a verified visited trip creates a pending, unpublished review',
    () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'user-1'),
        signedIn: true,
      );
      await firestore.collection('destinations').doc('dalat').set({
        'name': 'Da Lat',
        'nameLowerCase': 'da lat',
        'ratingCount': 0,
        'averageRating': 0.0,
      });
      await firestore.collection('trips').doc('trip-1').set({
        'userId': 'user-1',
        'destination': 'Da Lat',
        'destinationLowerCase': 'da lat',
        'isVisited': true,
        'status': 'visited',
      });

      final service = ReviewService(firestore: firestore, auth: auth);
      await service.submitOrUpdateReview(
        destinationId: 'dalat',
        rating: 5,
        comment: 'Chuyến đi tuyệt vời.',
        userName: 'Người dùng',
      );

      final submission = await firestore
          .collection('destination_review_submissions')
          .doc('dalat_user-1')
          .get();
      final publicReview = await firestore
          .collection('destinations')
          .doc('dalat')
          .collection('reviews')
          .doc('user-1')
          .get();
      final destination = await firestore
          .collection('destinations')
          .doc('dalat')
          .get();

      expect(submission.data()?['status'], 'pending');
      expect(submission.data()?['tripId'], 'trip-1');
      expect(publicReview.exists, isFalse);
      expect(destination.data()?['ratingCount'], 0);
      expect(destination.data()?['averageRating'], 0.0);
    },
  );

  test(
    'history review entry resolves its completed trip destination',
    () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'user-1'),
        signedIn: true,
      );
      await firestore.collection('destinations').doc('dalat').set({
        'name': 'Da Lat',
        'nameLowerCase': 'da lat',
      });
      await firestore.collection('trips').doc('trip-1').set({
        'userId': 'user-1',
        'destination': 'Da Lat',
        'destinationLowerCase': 'da lat',
        'isVisited': true,
        'status': 'visited',
      });

      final destinationId = await ReviewService(
        firestore: firestore,
        auth: auth,
      ).findDestinationIdForTrip('trip-1');

      expect(destinationId, 'dalat');
    },
  );

  test('a trip that is not visited cannot submit a review', () async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'user-1'),
      signedIn: true,
    );
    await firestore.collection('destinations').doc('dalat').set({
      'name': 'Da Lat',
      'nameLowerCase': 'da lat',
    });
    await firestore.collection('trips').doc('trip-1').set({
      'userId': 'user-1',
      'destination': 'Da Lat',
      'destinationLowerCase': 'da lat',
      'isVisited': false,
      'status': 'planned',
    });

    final service = ReviewService(firestore: firestore, auth: auth);
    await expectLater(
      service.submitOrUpdateReview(
        destinationId: 'dalat',
        rating: 4,
        comment: 'Tốt.',
      ),
      throwsA(isA<Exception>()),
    );

    final submissions = await firestore
        .collection('destination_review_submissions')
        .get();
    expect(submissions.docs, isEmpty);
  });

  test(
    'only explicitly approved reviews are returned to the community',
    () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'user-1'),
        signedIn: true,
      );
      final reviews = firestore
          .collection('destinations')
          .doc('dalat')
          .collection('reviews');
      await reviews.doc('approved-user').set({
        'status': 'approved',
        'rating': 5,
        'comment': 'Đã được duyệt.',
      });
      await reviews.doc('user-1').set({
        'rating': 4,
        'comment': 'Chưa có trạng thái kiểm duyệt.',
      });
      await reviews.doc('pending-user').set({
        'status': 'pending',
        'rating': 1,
        'comment': 'Đang chờ duyệt.',
      });

      final service = ReviewService(firestore: firestore, auth: auth);
      final visibleReviews = await service.getDestinationReviews('dalat').first;

      expect(visibleReviews, hasLength(1));
      expect(visibleReviews.single['id'], 'approved-user');
      expect(visibleReviews.single['comment'], 'Đã được duyệt.');
      expect(await service.getUserReview('dalat'), isNull);
    },
  );

  test(
    'admin review history includes pending and approved submissions',
    () async {
      final firestore = FakeFirebaseFirestore();
      await firestore
          .collection('destination_review_submissions')
          .doc('pending')
          .set({'status': 'pending', 'submittedAt': DateTime(2026, 12, 1)});
      await firestore
          .collection('destination_review_submissions')
          .doc('approved')
          .set({'status': 'approved', 'submittedAt': DateTime(2026, 12, 2)});

      final reviews = await AdminService(
        firestore: firestore,
        auth: MockFirebaseAuth(signedIn: true),
      ).getDestinationReviewSubmissionsStream().first;

      expect(
        reviews.docs.map((doc) => doc.data()['status']),
        containsAll(['pending', 'approved']),
      );
    },
  );

  test('admin approval publishes the review and updates the average', () async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'admin-1'),
      signedIn: true,
    );
    final submittedAt = DateTime(2026, 12, 11);
    await firestore.collection('destinations').doc('dalat').set({
      'ratingCount': 2,
      'averageRating': 4.0,
    });
    await firestore
        .collection('destination_review_submissions')
        .doc('dalat_user-1')
        .set({
          'destinationId': 'dalat',
          'destinationName': 'Da Lat',
          'tripId': 'trip-1',
          'userId': 'user-1',
          'userName': 'Người dùng',
          'userPhoto': '',
          'rating': 5.0,
          'comment': 'Rất đáng đi.',
          'status': 'pending',
          'submittedAt': submittedAt,
        });

    final service = AdminService(firestore: firestore, auth: auth);
    await service.approveDestinationReview('dalat_user-1');

    final published = await firestore
        .collection('destinations')
        .doc('dalat')
        .collection('reviews')
        .doc('user-1')
        .get();
    final destination = await firestore
        .collection('destinations')
        .doc('dalat')
        .get();
    final submission = await firestore
        .collection('destination_review_submissions')
        .doc('dalat_user-1')
        .get();

    expect(published.data()?['status'], 'approved');
    expect(published.data()?['rating'], 5.0);
    expect((published.data()?['createdAt'] as Timestamp).toDate(), submittedAt);
    expect(
      (published.data()?['submittedAt'] as Timestamp).toDate(),
      submittedAt,
    );
    expect(destination.data()?['ratingCount'], 3);
    expect(destination.data()?['averageRating'], closeTo(4.333333, 0.00001));
    expect(submission.data()?['status'], 'approved');
  });

  test(
    'approval updates an existing public rating without increasing count',
    () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'admin-1'),
        signedIn: true,
      );
      final submittedAt = DateTime(2026, 12, 11);
      await firestore.collection('destinations').doc('dalat').set({
        'ratingCount': 1,
        'averageRating': 2.0,
      });
      await firestore
          .collection('destinations')
          .doc('dalat')
          .collection('reviews')
          .doc('user-1')
          .set({
            'rating': 2.0,
            'comment': 'Cũ',
            'createdAt': DateTime(2026, 10, 30),
          });
      await firestore
          .collection('destination_review_submissions')
          .doc('dalat_user-1')
          .set({
            'destinationId': 'dalat',
            'userId': 'user-1',
            'rating': 5.0,
            'comment': 'Đã cập nhật.',
            'status': 'pending',
            'submittedAt': submittedAt,
          });

      final service = AdminService(firestore: firestore, auth: auth);
      await service.approveDestinationReview('dalat_user-1');

      final destination = await firestore
          .collection('destinations')
          .doc('dalat')
          .get();
      final publishedReview = await firestore
          .collection('destinations')
          .doc('dalat')
          .collection('reviews')
          .doc('user-1')
          .get();
      expect(destination.data()?['ratingCount'], 1);
      expect(destination.data()?['averageRating'], 5.0);
      expect(
        (publishedReview.data()?['createdAt'] as Timestamp).toDate(),
        submittedAt,
      );
    },
  );

  test('admin rejection leaves public ratings unchanged', () async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'admin-1'),
      signedIn: true,
    );
    await firestore.collection('destinations').doc('dalat').set({
      'name': 'Da Lat',
      'nameLowerCase': 'da lat',
      'ratingCount': 2,
      'averageRating': 4.0,
    });
    await firestore.collection('trips').doc('trip-1').set({
      'userId': 'user-1',
      'destination': 'Da Lat',
      'destinationLowerCase': 'da lat',
      'isVisited': true,
      'status': 'visited',
    });
    await firestore
        .collection('destination_review_submissions')
        .doc('dalat_user-1')
        .set({
          'destinationId': 'dalat',
          'userId': 'user-1',
          'rating': 1.0,
          'comment': 'Không phù hợp.',
          'status': 'pending',
        });

    final service = AdminService(firestore: firestore, auth: auth);
    await service.rejectDestinationReview('dalat_user-1');

    final destination = await firestore
        .collection('destinations')
        .doc('dalat')
        .get();
    final publicReview = await firestore
        .collection('destinations')
        .doc('dalat')
        .collection('reviews')
        .doc('user-1')
        .get();
    final submission = await firestore
        .collection('destination_review_submissions')
        .doc('dalat_user-1')
        .get();
    final archivedReviews = await firestore
        .collection('rejected_destination_review_archive')
        .get();

    expect(submission.data()?['status'], 'rejected');
    expect(archivedReviews.docs, hasLength(1));
    expect(archivedReviews.docs.single.data()['comment'], 'Không phù hợp.');
    expect(
      archivedReviews.docs.single.data()['sourceSubmissionId'],
      'dalat_user-1',
    );
    expect(
      (await service.getNegativeDestinationReviewsStream().first).docs,
      hasLength(1),
    );
    expect(publicReview.exists, isFalse);
    expect(destination.data()?['ratingCount'], 2);
    expect(destination.data()?['averageRating'], 4.0);

    await ReviewService(
      firestore: firestore,
      auth: MockFirebaseAuth(mockUser: MockUser(uid: 'user-1'), signedIn: true),
    ).submitOrUpdateReview(
      destinationId: 'dalat',
      tripId: 'trip-1',
      rating: 4,
      comment: 'Đã gửi lại sau khi chỉnh sửa.',
    );

    final resubmission = await firestore
        .collection('destination_review_submissions')
        .doc('dalat_user-1')
        .get();
    final archivedAfterResubmission = await firestore
        .collection('rejected_destination_review_archive')
        .get();
    final submissionsAfterResubmission = await firestore
        .collection('destination_review_submissions')
        .get();
    expect(resubmission.data()?['status'], 'pending');
    expect(submissionsAfterResubmission.docs, hasLength(1));
    expect(archivedAfterResubmission.docs, hasLength(1));
    expect(
      archivedAfterResubmission.docs.single.data()['comment'],
      'Không phù hợp.',
    );
  });

  test('admin can lock, change status, and unlock the same review', () async {
    final firestore = FakeFirebaseFirestore();
    final adminAuth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'admin-1'),
      signedIn: true,
    );
    final userAuth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'user-1'),
      signedIn: true,
    );
    await firestore.collection('destinations').doc('dalat').set({
      'name': 'Da Lat',
      'nameLowerCase': 'da lat',
      'ratingCount': 0,
      'averageRating': 0.0,
    });
    await firestore.collection('trips').doc('trip-1').set({
      'userId': 'user-1',
      'destination': 'Da Lat',
      'destinationLowerCase': 'da lat',
      'isVisited': true,
      'status': 'visited',
    });

    final reviewService = ReviewService(firestore: firestore, auth: userAuth);
    final adminService = AdminService(firestore: firestore, auth: adminAuth);
    await reviewService.submitOrUpdateReview(
      destinationId: 'dalat',
      tripId: 'trip-1',
      rating: 4,
      comment: 'Nhận xét ban đầu.',
    );

    await expectLater(
      adminService.updateDestinationReviewModeration(
        submissionId: 'dalat_user-1',
        status: 'pending',
        isLocked: true,
      ),
      throwsA(isA<StateError>()),
    );
    await adminService.updateDestinationReviewModeration(
      submissionId: 'dalat_user-1',
      status: 'approved',
      isLocked: true,
    );
    final lockedSubmission = await firestore
        .collection('destination_review_submissions')
        .doc('dalat_user-1')
        .get();
    expect(lockedSubmission.data()?['status'], 'approved');
    expect(lockedSubmission.data()?['isLocked'], isTrue);
    await expectLater(
      reviewService.submitOrUpdateReview(
        destinationId: 'dalat',
        tripId: 'trip-1',
        rating: 2,
        comment: 'Muốn sửa khi đã khóa.',
      ),
      throwsA(isA<Exception>()),
    );

    await adminService.updateDestinationReviewModeration(
      submissionId: 'dalat_user-1',
      status: 'pending',
      isLocked: false,
    );
    await reviewService.submitOrUpdateReview(
      destinationId: 'dalat',
      tripId: 'trip-1',
      rating: 5,
      comment: 'Đã cập nhật sau khi được mở khóa.',
    );

    final submissions = await firestore
        .collection('destination_review_submissions')
        .get();
    expect(submissions.docs, hasLength(1));
    expect(submissions.docs.single.id, 'dalat_user-1');
    expect(submissions.docs.single.data()['status'], 'pending');
    expect(submissions.docs.single.data()['isLocked'], isFalse);
    expect(
      submissions.docs.single.data()['comment'],
      'Đã cập nhật sau khi được mở khóa.',
    );
  });

  test(
    'changing an approved review to rejected removes its public rating',
    () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'admin-1'),
        signedIn: true,
      );
      await firestore.collection('destinations').doc('dalat').set({
        'ratingCount': 1,
        'averageRating': 4.0,
      });
      await firestore
          .collection('destinations')
          .doc('dalat')
          .collection('reviews')
          .doc('user-1')
          .set({'rating': 4.0, 'status': 'approved'});
      await firestore
          .collection('destination_review_submissions')
          .doc('dalat_user-1')
          .set({
            'destinationId': 'dalat',
            'userId': 'user-1',
            'rating': 4.0,
            'comment': 'Không còn phù hợp.',
            'status': 'approved',
          });

      await AdminService(
        firestore: firestore,
        auth: auth,
      ).updateDestinationReviewModeration(
        submissionId: 'dalat_user-1',
        status: 'rejected',
      );

      final publicReview = await firestore
          .collection('destinations')
          .doc('dalat')
          .collection('reviews')
          .doc('user-1')
          .get();
      final destination = await firestore
          .collection('destinations')
          .doc('dalat')
          .get();
      expect(publicReview.exists, isFalse);
      expect(destination.data()?['ratingCount'], 0);
      expect(destination.data()?['averageRating'], 0.0);
    },
  );
}
