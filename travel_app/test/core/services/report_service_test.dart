import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/core/services/report_service.dart';

void main() {
  group('ReportService.submitReport', () {
    test('stores a report linked to the signed-in user and target', () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'reporter-1', displayName: 'Test User'),
      );
      final service = ReportService(firestore: firestore, auth: auth);

      await service.submitReport(
        targetType: ReportTargetType.review,
        targetId: 'destination-1',
        targetSubId: 'reviewer-2',
        targetOwnerId: 'reviewer-2',
        targetName: 'Đà Lạt',
        reasonCode: 'inappropriate_content',
        reasonLabel: 'Nội dung không phù hợp',
        description: 'Đánh giá có nội dung xúc phạm.',
      );

      final reports = await firestore.collection('reports').get();
      final report = reports.docs.single.data();
      expect(report['reporterId'], 'reporter-1');
      expect(report['targetType'], 'review');
      expect(report['targetId'], 'destination-1');
      expect(report['targetSubId'], 'reviewer-2');
      expect(report['status'], 'new');
      expect(report['description'], 'Đánh giá có nội dung xúc phạm.');
    });

    test('rejects an empty description without creating a report', () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'reporter-1'),
      );
      final service = ReportService(firestore: firestore, auth: auth);

      await expectLater(
        service.submitReport(
          targetType: ReportTargetType.destination,
          targetId: 'destination-1',
          targetName: 'Đà Lạt',
          reasonCode: 'incorrect_info',
          reasonLabel: 'Thông tin không chính xác',
          description: '  ',
        ),
        throwsArgumentError,
      );

      final reports = await firestore.collection('reports').get();
      expect(reports.docs, isEmpty);
    });

    test('requires a signed-in user', () async {
      final service = ReportService(
        firestore: FakeFirebaseFirestore(),
        auth: MockFirebaseAuth(),
      );

      await expectLater(
        service.submitReport(
          targetType: ReportTargetType.destination,
          targetId: 'destination-1',
          targetName: 'Đà Lạt',
          reasonCode: 'incorrect_info',
          reasonLabel: 'Thông tin không chính xác',
          description: 'Thông tin địa chỉ không đúng.',
        ),
        throwsStateError,
      );
    });
  });

  test('admin updates report status and decision note', () async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'admin-1'),
    );
    final service = ReportService(firestore: firestore, auth: auth);
    final document = await firestore.collection('reports').add({
      'reporterId': 'reporter-1',
      'targetName': 'Đà Lạt',
      'status': 'new',
      'adminNote': '',
    });

    await service.updateReport(
      reportId: document.id,
      status: 'resolved',
      adminNote: 'Đã cập nhật thông tin địa điểm.',
    );

    final updated = (await document.get()).data()!;
    expect(updated['status'], 'resolved');
    expect(updated['adminNote'], 'Đã cập nhật thông tin địa điểm.');
    expect(updated['reviewedBy'], 'admin-1');

    final notifications = await firestore
        .collection('users')
        .doc('reporter-1')
        .collection('notifications')
        .get();
    expect(notifications.docs, hasLength(1));
    expect(notifications.docs.single.data()['type'], 'report_update');
    expect(
      notifications.docs.single.data()['body'],
      contains('Đã cập nhật thông tin địa điểm.'),
    );

    await service.updateReport(
      reportId: document.id,
      status: 'resolved',
      adminNote: 'Đã cập nhật thông tin địa điểm.',
    );
    final notificationsAfterNoOp = await firestore
        .collection('users')
        .doc('reporter-1')
        .collection('notifications')
        .get();
    expect(notificationsAfterNoOp.docs, hasLength(1));
  });

  test('loads a report by its id for the reporting user', () async {
    final firestore = FakeFirebaseFirestore();
    final report = await firestore.collection('reports').add({
      'reporterId': 'reporter-1',
      'targetName': 'Quy Nhơn',
      'description': 'Thông tin địa điểm chưa chính xác.',
    });
    final service = ReportService(
      firestore: firestore,
      auth: MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'reporter-1'),
      ),
    );

    final details = await service.getReportDetails(report.id);

    expect(details?['targetName'], 'Quy Nhơn');
    expect(details?['description'], 'Thông tin địa điểm chưa chính xác.');
  });
}
