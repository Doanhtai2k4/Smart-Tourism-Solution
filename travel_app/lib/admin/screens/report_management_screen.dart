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
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'all';
  String _searchQuery = '';
  int _currentPage = 0;
  int _pageSize = 20;

  static const _filters = [
    ('all', 'Tất cả'),
    ('new', 'Mới'),
    ('reviewing', 'Đang xử lý'),
    ('resolved', 'Đã giải quyết'),
    ('dismissed', 'Từ chối'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
          final query = _searchQuery.trim().toLowerCase();
          final reports = allReports.where((report) {
            final data = report.data();
            if (_statusFilter != 'all' &&
                _reportStatus(data) != _statusFilter) {
              return false;
            }
            if (query.isEmpty) return true;
            final searchableValues = [
              data['reporterName'],
              data['reporterId'],
              data['targetName'],
              data['targetId'],
              data['targetOwnerId'],
              data['targetSubId'],
              data['targetType'],
              data['reasonLabel'],
              data['description'],
              data['adminNote'],
            ];
            return searchableValues.whereType<Object>().any(
              (value) => value.toString().toLowerCase().contains(query),
            );
          }).toList();
          final pageCount = reports.isEmpty
              ? 1
              : (reports.length + _pageSize - 1) ~/ _pageSize;
          final page = _currentPage < pageCount ? _currentPage : pageCount - 1;
          final pageReports = reports
              .skip(page * _pageSize)
              .take(_pageSize)
              .toList();
          final statusCounts = {
            for (final filter in _filters)
              filter.$1: filter.$1 == 'all'
                  ? allReports.length
                  : allReports
                        .where(
                          (report) => _reportStatus(report.data()) == filter.$1,
                        )
                        .length,
          };

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() {
                    _searchQuery = value;
                    _currentPage = 0;
                  }),
                  decoration: InputDecoration(
                    hintText:
                        'Tìm theo người báo cáo, nội dung, lý do, mô tả...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _currentPage = 0;
                              });
                            },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    for (final filter in _filters) ...[
                      ChoiceChip(
                        label: Text(
                          '${filter.$2} (${statusCounts[filter.$1]})',
                        ),
                        selected: _statusFilter == filter.$1,
                        onSelected: (_) => setState(() {
                          _statusFilter = filter.$1;
                          _currentPage = 0;
                        }),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${reports.length} báo cáo',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: reports.isEmpty
                    ? Center(
                        child: Text(
                          _statusFilter == 'all' && _searchQuery.isEmpty
                              ? 'Chưa có báo cáo nào.'
                              : 'Không tìm thấy báo cáo phù hợp.',
                          style: const TextStyle(color: Color(0xFF64748B)),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth >= 900) {
                            return _buildReportTable(
                              pageReports,
                              totalCount: reports.length,
                              page: page,
                              pageCount: pageCount,
                            );
                          }
                          return _buildReportList(
                            pageReports,
                            totalCount: reports.length,
                            page: page,
                            pageCount: pageCount,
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

  Widget _buildReportTable(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> reports, {
    required int totalCount,
    required int page,
    required int pageCount,
  }) {
    return Column(
      children: [
        Expanded(
          child: Card(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 1050),
                  child: DataTable(
                    columnSpacing: 20,
                    horizontalMargin: 18,
                    dataRowMinHeight: 68,
                    dataRowMaxHeight: 76,
                    headingRowColor: const WidgetStatePropertyAll(
                      Color(0xFFF1F5F9),
                    ),
                    columns: const [
                      DataColumn(label: Text('STT')),
                      DataColumn(label: Text('NỘI DUNG BỊ BÁO CÁO')),
                      DataColumn(label: Text('NGƯỜI BÁO CÁO')),
                      DataColumn(label: Text('LÝ DO / MÔ TẢ')),
                      DataColumn(label: Text('THỜI GIAN')),
                      DataColumn(label: Text('TRẠNG THÁI')),
                      DataColumn(label: Text('THAO TÁC')),
                    ],
                    rows: reports.asMap().entries.map((indexedReport) {
                      final report = indexedReport.value;
                      final data = report.data();
                      final serialNumber =
                          page * _pageSize + indexedReport.key + 1;
                      return DataRow(
                        cells: [
                          DataCell(
                            Text(
                              '$serialNumber',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          DataCell(
                            SizedBox(
                              width: 180,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['targetName']?.toString() ??
                                        'Không rõ nội dung',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${_targetTypeLabel(data['targetType']?.toString())} · '
                                    '${data['targetId']?.toString() ?? 'Không có ID'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            onTap: () => _openReport(report.id, data),
                          ),
                          DataCell(
                            SizedBox(
                              width: 140,
                              child: Text(
                                data['reporterName']?.toString().isNotEmpty ==
                                        true
                                    ? data['reporterName'].toString()
                                    : 'Người dùng',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            onTap: () => _openReport(report.id, data),
                          ),
                          DataCell(
                            SizedBox(
                              width: 220,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['reasonLabel']?.toString() ??
                                        'Báo cáo nội dung',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    data['description']?.toString() ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            onTap: () => _openReport(report.id, data),
                          ),
                          DataCell(
                            SizedBox(
                              width: 130,
                              child: Text(_reportDateLabel(data)),
                            ),
                            onTap: () => _openReport(report.id, data),
                          ),
                          DataCell(
                            _ReportStatusChip(status: _reportStatus(data)),
                          ),
                          DataCell(
                            IconButton(
                              tooltip: 'Xem và xử lý báo cáo',
                              onPressed: () => _openReport(report.id, data),
                              icon: const Icon(Icons.open_in_new),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ),
        _buildPagination(
          totalCount: totalCount,
          page: page,
          pageCount: pageCount,
        ),
      ],
    );
  }

  Widget _buildReportList(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> reports, {
    required int totalCount,
    required int page,
    required int pageCount,
  }) {
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            itemCount: reports.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final report = reports[index];
              final data = report.data();
              final serialNumber = page * _pageSize + index + 1;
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
                      Text(
                        '#$serialNumber',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          data['reasonLabel']?.toString() ?? 'Báo cáo nội dung',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      _ReportStatusChip(status: _reportStatus(data)),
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
                          ' · ${_reportDateLabel(data)}',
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
        _buildPagination(
          totalCount: totalCount,
          page: page,
          pageCount: pageCount,
        ),
      ],
    );
  }

  Widget _buildPagination({
    required int totalCount,
    required int page,
    required int pageCount,
  }) {
    final start = totalCount == 0 ? 0 : page * _pageSize + 1;
    final end = page * _pageSize + _pageSize < totalCount
        ? page * _pageSize + _pageSize
        : totalCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            '$start–$end trên $totalCount báo cáo',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Mỗi trang', style: TextStyle(fontSize: 12)),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: _pageSize,
                underline: const SizedBox.shrink(),
                items: const [10, 20, 50]
                    .map(
                      (size) =>
                          DropdownMenuItem(value: size, child: Text('$size')),
                    )
                    .toList(),
                onChanged: (size) {
                  if (size == null) return;
                  setState(() {
                    _pageSize = size;
                    _currentPage = 0;
                  });
                },
              ),
              IconButton(
                tooltip: 'Trang trước',
                onPressed: page == 0
                    ? null
                    : () => setState(() => _currentPage = page - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              Text('${page + 1}/$pageCount'),
              IconButton(
                tooltip: 'Trang sau',
                onPressed: page + 1 >= pageCount
                    ? null
                    : () => setState(() => _currentPage = page + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _reportStatus(Map<String, dynamic> data) =>
      data['status']?.toString() ?? 'new';

  String _reportDateLabel(Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    return createdAt is Timestamp
        ? DateFormat('dd/MM/yyyy HH:mm').format(createdAt.toDate())
        : 'Đang cập nhật thời gian';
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
