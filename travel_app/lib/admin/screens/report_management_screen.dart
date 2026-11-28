import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/services/report_service.dart';

class ReportManagementScreen extends StatefulWidget {
  const ReportManagementScreen({super.key});

  @override
  State<ReportManagementScreen> createState() => _ReportManagementScreenState();
}

class _ReportManagementScreenState extends State<ReportManagementScreen> {
  final ReportService _reportService = ReportService();
  String _statusFilter = 'all';

  static const _filters = [
    ('all', 'Tất cả'),
    ('new', 'Mới'),
    ('reviewing', 'Đang xử lý'),
    ('resolved', 'Đã giải quyết'),
    ('dismissed', 'Từ chối'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Báo cáo người dùng',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _reportService.getReportsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Không tải được báo cáo: ${snapshot.error}'),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allReports = snapshot.data?.docs ?? [];
          final reports = _statusFilter == 'all'
              ? allReports
              : allReports
                    .where((report) => report.data()['status'] == _statusFilter)
                    .toList();

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    for (final filter in _filters) ...[
                      ChoiceChip(
                        label: Text(filter.$2),
                        selected: _statusFilter == filter.$1,
                        onSelected: (_) =>
                            setState(() => _statusFilter = filter.$1),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: reports.isEmpty
                    ? Center(
                        child: Text(
                          _statusFilter == 'all'
                              ? 'Chưa có báo cáo nào.'
                              : 'Không có báo cáo ở trạng thái này.',
                          style: const TextStyle(color: Color(0xFF64748B)),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        itemCount: reports.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final report = reports[index];
                          final data = report.data();
                          final createdAt = data['createdAt'];
                          final dateLabel = createdAt is Timestamp
                              ? DateFormat(
                                  'dd/MM/yyyy HH:mm',
                                ).format(createdAt.toDate())
                              : 'Đang cập nhật thời gian';

                          return Card(
                            color: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            child: ListTile(
                              isThreeLine: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 8,
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      data['reasonLabel']?.toString() ??
                                          'Báo cáo nội dung',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  _ReportStatusChip(
                                    status: data['status']?.toString() ?? 'new',
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${_targetTypeLabel(data['targetType']?.toString())}: '
                                      '${data['targetName'] ?? 'Không rõ nội dung'}',
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${data['reporterName']?.toString().isNotEmpty == true ? data['reporterName'] : 'Người dùng'}'
                                      ' · $dateLabel',
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      data['description']?.toString() ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right,
                                color: Color(0xFF64748B),
                              ),
                              onTap: () => _openReport(report.id, data),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openReport(String reportId, Map<String, dynamic> report) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (context) =>
          _ReportDetailsDialog(reportId: reportId, report: report),
    );
    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã cập nhật trạng thái báo cáo.')),
      );
    }
  }
}

class _ReportDetailsDialog extends StatefulWidget {
  final String reportId;
  final Map<String, dynamic> report;

  const _ReportDetailsDialog({required this.reportId, required this.report});

  @override
  State<_ReportDetailsDialog> createState() => _ReportDetailsDialogState();
}

class _ReportDetailsDialogState extends State<_ReportDetailsDialog> {
  final ReportService _reportService = ReportService();
  late final TextEditingController _noteController;
  late String _status;
  bool _isSaving = false;

  static const _statuses = [
    ('new', 'Mới'),
    ('reviewing', 'Đang xử lý'),
    ('resolved', 'Đã giải quyết'),
    ('dismissed', 'Từ chối'),
  ];

  @override
  void initState() {
    super.initState();
    _status = widget.report['status']?.toString() ?? 'new';
    _noteController = TextEditingController(
      text: widget.report['adminNote']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return AlertDialog(
      title: const Text('Chi tiết báo cáo'),
      scrollable: true,
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow(
              'Nội dung',
              '${_targetTypeLabel(report['targetType']?.toString())}: '
                  '${report['targetName'] ?? 'Không rõ'}',
            ),
            _detailRow('ID nội dung', report['targetId']?.toString() ?? ''),
            _detailRow('Lý do', report['reasonLabel']?.toString() ?? 'Khác'),
            _detailRow(
              'Người báo cáo',
              report['reporterName']?.toString().isNotEmpty == true
                  ? report['reporterName'].toString()
                  : 'Người dùng',
            ),
            _detailRow(
              'ID người báo cáo',
              report['reporterId']?.toString() ?? '',
            ),
            if (report['targetOwnerId'] != null)
              _detailRow('ID chủ nội dung', report['targetOwnerId'].toString()),
            if (report['targetSubId'] != null)
              _detailRow('ID nội dung phụ', report['targetSubId'].toString()),
            const SizedBox(height: 12),
            const Text(
              'Mô tả của người dùng',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(report['description']?.toString() ?? ''),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Trạng thái'),
              items: [
                for (final status in _statuses)
                  DropdownMenuItem(value: status.$1, child: Text(status.$2)),
              ],
              onChanged: _isSaving
                  ? null
                  : (value) {
                      if (value != null) setState(() => _status = value);
                    },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              enabled: !_isSaving,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Phản hồi cho người báo cáo',
                hintText: 'Người báo cáo sẽ nhận được nội dung này...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Đóng'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Lưu xử lý'),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await _reportService.updateReport(
        reportId: widget.reportId,
        status: _status,
        adminNote: _noteController.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không cập nhật được báo cáo: $error')),
      );
    }
  }
}

class _ReportStatusChip extends StatelessWidget {
  final String status;

  const _ReportStatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'reviewing' => ('Đang xử lý', const Color(0xFFD97706)),
      'resolved' => ('Đã giải quyết', const Color(0xFF15803D)),
      'dismissed' => ('Từ chối', const Color(0xFF64748B)),
      _ => ('Mới', const Color(0xFF2563EB)),
    };

    return Chip(
      label: Text(label),
      labelStyle: TextStyle(color: color, fontSize: 11),
      backgroundColor: color.withAlpha(20),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}

String _targetTypeLabel(String? type) => switch (type) {
  'destination' => 'Địa điểm',
  'trip' => 'Chuyến đi',
  'review' => 'Đánh giá',
  _ => 'Nội dung',
};
