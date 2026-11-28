import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum ReportTargetType { destination, trip, review }

class ReportService {
  ReportService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<void> submitReport({
    required ReportTargetType targetType,
    required String targetId,
    required String targetName,
    required String reasonCode,
    required String reasonLabel,
    required String description,
    String? targetSubId,
    String? targetOwnerId,
  }) async {
    final reporter = _auth.currentUser;
    if (reporter == null) {
      throw StateError('Vui lòng đăng nhập để gửi báo cáo.');
    }

    final trimmedDescription = description.trim();
    if (targetId.trim().isEmpty || targetName.trim().isEmpty) {
      throw ArgumentError('Báo cáo cần có nội dung được liên kết.');
    }
    if (trimmedDescription.isEmpty || trimmedDescription.length > 1000) {
      throw ArgumentError('Nội dung báo cáo phải dài từ 1 đến 1000 ký tự.');
    }

    final report = <String, dynamic>{
      'reporterId': reporter.uid,
      'reporterName': reporter.displayName ?? '',
      'targetType': targetType.name,
      'targetId': targetId,
      'targetName': targetName,
      'reasonCode': reasonCode,
      'reasonLabel': reasonLabel,
      'description': trimmedDescription,
      'status': 'new',
      'adminNote': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (targetSubId != null) report['targetSubId'] = targetSubId;
    if (targetOwnerId != null) report['targetOwnerId'] = targetOwnerId;
    await _firestore.collection('reports').add(report);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getReportsStream() {
    return _firestore
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .limit(500)
        .snapshots();
  }

  Future<Map<String, dynamic>?> getReportDetails(String reportId) async {
    final snapshot = await _firestore.collection('reports').doc(reportId).get();
    return snapshot.data();
  }

  Future<void> updateReport({
    required String reportId,
    required String status,
    required String adminNote,
  }) async {
    const allowedStatuses = {'new', 'reviewing', 'resolved', 'dismissed'};
    if (!allowedStatuses.contains(status)) {
      throw ArgumentError.value(
        status,
        'status',
        'Trạng thái báo cáo không hợp lệ.',
      );
    }

    final reportRef = _firestore.collection('reports').doc(reportId);
    final trimmedNote = adminNote.trim();

    await _firestore.runTransaction((transaction) async {
      final reportSnapshot = await transaction.get(reportRef);
      if (!reportSnapshot.exists) {
        throw StateError('Không tìm thấy báo cáo cần cập nhật.');
      }

      final report = reportSnapshot.data()!;
      final statusChanged = report['status'] != status;
      final noteChanged = report['adminNote'] != trimmedNote;

      transaction.update(reportRef, {
        'status': status,
        'adminNote': trimmedNote,
        'reviewedBy': _auth.currentUser?.uid,
        'updatedAt': FieldValue.serverTimestamp(),
        'resolvedAt': status == 'resolved' || status == 'dismissed'
            ? FieldValue.serverTimestamp()
            : FieldValue.delete(),
      });

      final reporterId = report['reporterId']?.toString();
      if ((statusChanged || noteChanged) &&
          reporterId != null &&
          reporterId.isNotEmpty) {
        final notificationRef = _firestore
            .collection('users')
            .doc(reporterId)
            .collection('notifications')
            .doc();
        final targetName =
            report['targetName']?.toString() ?? 'nội dung bạn báo cáo';
        final note = trimmedNote.isEmpty ? '' : ' Phản hồi: $trimmedNote';

        transaction.set(notificationRef, {
          'title': 'Cập nhật báo cáo của bạn',
          'body':
              'Báo cáo "$targetName" đã chuyển sang trạng thái ${_statusLabel(status)}.$note',
          'type': 'report_update',
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
          'reportId': reportId,
        });
      }
    });
  }

  String _statusLabel(String status) => switch (status) {
    'new' => 'Mới',
    'reviewing' => 'Đang xử lý',
    'resolved' => 'Đã giải quyết',
    'dismissed' => 'Đã đóng',
    _ => status,
  };
}
