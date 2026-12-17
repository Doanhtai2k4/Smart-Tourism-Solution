import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/admin_service.dart';

class ReviewModerationScreen extends StatefulWidget {
  const ReviewModerationScreen({super.key});

  @override
  State<ReviewModerationScreen> createState() => _ReviewModerationScreenState();
}

class _ReviewModerationScreenState extends State<ReviewModerationScreen> {
  static const _filters = [
    ('all', 'Tất cả'),
    ('pending', 'Chờ duyệt'),
    ('approved', 'Đã duyệt'),
    ('rejected', 'Từ chối'),
    ('locked', 'Đã khóa'),
  ];

  final AdminService _adminService = AdminService();
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _processingReviews = {};
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _submissionsStream =
      _adminService.getDestinationReviewSubmissionsStream();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _rejectedStream =
      _adminService.getNegativeDestinationReviewsStream();

  String _statusFilter = 'all';
  String _searchQuery = '';
  int _currentPage = 0;
  int _pageSize = 20;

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
          'Quản lý đánh giá',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _buildReviewStreams(),
    );
  }

  Widget _buildReviewStreams() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _submissionsStream,
      builder: (context, submissionsSnapshot) {
        if (submissionsSnapshot.hasError) {
          return _errorState(submissionsSnapshot.error!);
        }
        if (submissionsSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _rejectedStream,
          builder: (context, archiveSnapshot) {
            if (archiveSnapshot.hasError) {
              return _errorState(archiveSnapshot.error!);
            }
            if (archiveSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final entries = _mergeEntries(
              submissionsSnapshot.data?.docs ?? const [],
              archiveSnapshot.data?.docs ?? const [],
            );
            return _buildReviewList(entries);
          },
        );
      },
    );
  }

  Widget _errorState(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Không tải được dữ liệu đánh giá: $error',
          style: const TextStyle(color: Color(0xFFDC2626)),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  List<_ReviewEntry> _mergeEntries(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> submissions,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> rejectedArchives,
  ) {
    final submissionIds = submissions.map((doc) => doc.id).toSet();
    final rejectedHistory = <String, List<Map<String, dynamic>>>{};
    for (final doc in rejectedArchives) {
      final sourceId = doc.data()['sourceSubmissionId'];
      if (sourceId is String) {
        rejectedHistory.putIfAbsent(sourceId, () => []).add({
          ...doc.data(),
          'archiveId': doc.id,
        });
      }
    }

    final entries = <_ReviewEntry>[
      for (final doc in submissions)
        _ReviewEntry(
          id: doc.id,
          data: {
            ...doc.data(),
            if (rejectedHistory[doc.id]?.isNotEmpty == true)
              'rejectedHistory': rejectedHistory[doc.id],
          },
        ),
      for (final doc in rejectedArchives)
        if (!submissionIds.contains(
          doc.data()['sourceSubmissionId']?.toString(),
        ))
          _ReviewEntry(id: doc.id, data: doc.data(), isArchived: true),
    ];

    entries.sort((a, b) {
      final aDate = _submissionDate(a.data);
      final bDate = _submissionDate(b.data);
      if (aDate == null || bDate == null) return 0;
      return bDate.compareTo(aDate);
    });
    return entries;
  }

  Widget _buildReviewList(List<_ReviewEntry> entries) {
    final query = _searchQuery.trim().toLowerCase();
    final filteredEntries = entries.where((entry) {
      final status = entry.status;
      if (_statusFilter == 'locked' && !entry.isLocked) return false;
      if (_statusFilter != 'all' &&
          _statusFilter != 'locked' &&
          status != _statusFilter) {
        return false;
      }
      if (query.isEmpty) return true;

      final searchableValues = [
        entry.data['userName'],
        entry.data['userId'],
        entry.data['userEmail'],
        entry.data['destinationName'],
        entry.data['destinationId'],
        entry.data['tripId'],
        entry.data['comment'],
        entry.data['moderationNote'],
        entry.data['moderatedBy'],
      ];
      return searchableValues.whereType<Object>().any(
        (value) => value.toString().toLowerCase().contains(query),
      );
    }).toList();
    final pendingCount = entries
        .where((entry) => entry.status == 'pending')
        .length;
    final approvedCount = entries
        .where((entry) => entry.status == 'approved')
        .length;
    final rejectedCount = entries
        .where((entry) => entry.status == 'rejected')
        .length;
    final lockedCount = entries.where((entry) => entry.isLocked).length;
    final pageCount = filteredEntries.isEmpty
        ? 1
        : (filteredEntries.length + _pageSize - 1) ~/ _pageSize;
    final page = _currentPage < pageCount ? _currentPage : pageCount - 1;
    final pageEntries = filteredEntries
        .skip(page * _pageSize)
        .take(_pageSize)
        .toList();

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
              hintText: 'Tìm theo người dùng, địa điểm, chuyến đi, nhận xét...',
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Row(
            children: [
              for (final filter in _filters) ...[
                ChoiceChip(
                  label: Text(
                    '${filter.$2} (${switch (filter.$1) {
                      'pending' => pendingCount,
                      'approved' => approvedCount,
                      'rejected' => rejectedCount,
                      'locked' => lockedCount,
                      _ => entries.length,
                    }})',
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
              '${filteredEntries.length} đánh giá',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          ),
        ),
        Expanded(
          child: filteredEntries.isEmpty
              ? Center(
                  child: Text(
                    entries.isEmpty
                        ? 'Chưa có đánh giá nào.'
                        : 'Không tìm thấy đánh giá phù hợp.',
                    style: const TextStyle(color: Color(0xFF64748B)),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 900) {
                      return _buildReviewTable(
                        pageEntries,
                        totalCount: filteredEntries.length,
                        page: page,
                        pageCount: pageCount,
                      );
                    }
                    return _buildCompactList(
                      pageEntries,
                      totalCount: filteredEntries.length,
                      page: page,
                      pageCount: pageCount,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildReviewTable(
    List<_ReviewEntry> entries, {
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
                  constraints: const BoxConstraints(minWidth: 1120),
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
                      DataColumn(label: Text('ĐỊA ĐIỂM')),
                      DataColumn(label: Text('NGƯỜI ĐÁNH GIÁ')),
                      DataColumn(label: Text('SAO')),
                      DataColumn(label: Text('NHẬN XÉT')),
                      DataColumn(label: Text('THỜI GIAN')),
                      DataColumn(label: Text('TRẠNG THÁI')),
                      DataColumn(label: Text('THAO TÁC')),
                    ],
                    rows: entries
                        .asMap()
                        .entries
                        .map(
                          (indexedEntry) => _buildDataRow(
                            indexedEntry.value,
                            page * _pageSize + indexedEntry.key + 1,
                          ),
                        )
                        .toList(),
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

  DataRow _buildDataRow(_ReviewEntry entry, int serialNumber) {
    final review = entry.data;
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    final submittedAt = _submissionDate(review);

    return DataRow(
      cells: [
        DataCell(
          SizedBox(
            width: 42,
            child: Text(
              '$serialNumber',
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 150,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _valueOr(review['destinationName'], 'Không rõ địa điểm'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  'ID: ${_valueOr(review['destinationId'], '—')}',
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
          onTap: () => _showReviewDetails(entry),
        ),
        DataCell(
          SizedBox(
            width: 150,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _valueOr(review['userName'], 'Ẩn danh'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  _valueOr(review['userId'], 'Không có ID'),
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
          onTap: () => _showReviewDetails(entry),
        ),
        DataCell(_RatingSummary(rating: rating)),
        DataCell(
          SizedBox(
            width: 230,
            child: Text(
              (review['comment'] as String?)?.trim().isNotEmpty == true
                  ? review['comment'] as String
                  : 'Không có lời nhận xét.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF475569)),
            ),
          ),
          onTap: () => _showReviewDetails(entry),
        ),
        DataCell(
          SizedBox(
            width: 130,
            child: Text(
              _formatDateTime(submittedAt),
              style: const TextStyle(fontSize: 12),
            ),
          ),
          onTap: () => _showReviewDetails(entry),
        ),
        DataCell(
          _ReviewStatusChip(status: entry.status, isLocked: entry.isLocked),
        ),
        DataCell(_buildActions(entry)),
      ],
    );
  }

  Widget _buildCompactList(
    List<_ReviewEntry> entries, {
    required int totalCount,
    required int page,
    required int pageCount,
  }) {
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) => _buildSubmissionCard(
              entries[index],
              page * _pageSize + index + 1,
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
            '$start–$end trên $totalCount đánh giá',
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

  Widget _buildSubmissionCard(_ReviewEntry entry, int serialNumber) {
    final review = entry.data;
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    final submittedAt = _submissionDate(review);

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showReviewDetails(entry),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _RatingSummary(rating: rating),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _valueOr(review['destinationName'], 'Không rõ địa điểm'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF1E293B),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _ReviewStatusChip(
                    status: entry.status,
                    isLocked: entry.isLocked,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '#$serialNumber · '
                '${_valueOr(review['userName'], 'Ẩn danh')} · '
                '${_formatDateTime(submittedAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
              const SizedBox(height: 6),
              Text(
                (review['comment'] as String?)?.trim().isNotEmpty == true
                    ? review['comment'] as String
                    : 'Không có lời nhận xét.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF475569)),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Chuyến đi: ${_valueOr(review['tripId'], '—')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                      ),
                    ),
                  ),
                  _buildActions(entry),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActions(_ReviewEntry entry) {
    final isPending =
        entry.data['status'] == 'pending' &&
        !entry.isArchived &&
        !entry.isLocked;
    final isProcessing = _processingReviews.contains(entry.id);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Xem đầy đủ',
          visualDensity: VisualDensity.compact,
          onPressed: () => _showReviewDetails(entry),
          icon: const Icon(Icons.visibility_outlined, size: 20),
        ),
        if (!entry.isArchived)
          IconButton(
            tooltip: entry.isLocked ? 'Mở khóa chỉnh sửa' : 'Khóa chỉnh sửa',
            visualDensity: VisualDensity.compact,
            onPressed:
                isProcessing || (entry.status == 'pending' && !entry.isLocked)
                ? null
                : () => _toggleReviewLock(entry),
            color: entry.isLocked
                ? const Color(0xFF2563EB)
                : const Color(0xFF64748B),
            icon: Icon(
              entry.isLocked ? Icons.lock_open_outlined : Icons.lock_outline,
              size: 20,
            ),
          ),
        if (isPending) ...[
          IconButton(
            tooltip: 'Duyệt công khai',
            visualDensity: VisualDensity.compact,
            onPressed: isProcessing ? null : () => _approveReview(entry.id),
            color: const Color(0xFF059669),
            icon: isProcessing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline, size: 20),
          ),
          IconButton(
            tooltip: 'Từ chối',
            visualDensity: VisualDensity.compact,
            onPressed: isProcessing ? null : () => _rejectReview(entry.id),
            color: const Color(0xFFDC2626),
            icon: const Icon(Icons.block_outlined, size: 20),
          ),
        ],
      ],
    );
  }

  Future<void> _showReviewDetails(_ReviewEntry entry) {
    final review = entry.data;
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    final submittedAt = _submissionDate(review);
    final moderatedAt = _dateValue(review['moderatedAt']);

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        var selectedStatus = review['status'] as String? ?? 'pending';
        var isLocked = entry.isLocked;
        var isSaving = false;
        const statuses = [
          ('pending', 'Chờ duyệt'),
          ('approved', 'Đã duyệt'),
          ('rejected', 'Từ chối'),
        ];

        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    _valueOr(review['destinationName'], 'Đánh giá địa điểm'),
                  ),
                ),
                _ReviewStatusChip(
                  status: entry.status,
                  isLocked: entry.isLocked,
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detailRow(
                      'Người đánh giá',
                      _valueOr(review['userName'], 'Ẩn danh'),
                    ),
                    _detailRow(
                      'ID người dùng',
                      _valueOr(review['userId'], 'Không có'),
                    ),
                    if (review['userEmail'] != null)
                      _detailRow('Email', review['userEmail'].toString()),
                    _detailRow('Gửi lúc', _formatDateTime(submittedAt)),
                    if (review['tripId'] != null)
                      _detailRow('Mã chuyến đi', review['tripId'].toString()),
                    if (review['destinationId'] != null)
                      _detailRow(
                        'Mã địa điểm',
                        review['destinationId'].toString(),
                      ),
                    if (moderatedAt != null)
                      _detailRow(
                        'Được xử lý lúc',
                        _formatDateTime(moderatedAt),
                      ),
                    if (review['moderatedBy'] != null)
                      _detailRow(
                        'Admin xử lý',
                        review['moderatedBy'].toString(),
                      ),
                    const SizedBox(height: 12),
                    _RatingSummary(rating: rating),
                    const SizedBox(height: 12),
                    Text(
                      (review['comment'] as String?)?.trim().isNotEmpty == true
                          ? review['comment'] as String
                          : 'Không có lời nhận xét.',
                      style: const TextStyle(height: 1.5),
                    ),
                    if (review['moderationNote']?.toString().isNotEmpty ==
                        true) ...[
                      const SizedBox(height: 12),
                      _detailRow(
                        'Ghi chú kiểm duyệt',
                        review['moderationNote'].toString(),
                      ),
                    ],
                    if (review['rejectedHistory'] case final List history
                        when history.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      Text(
                        'Lịch sử nhận xét bị từ chối (${history.length})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      for (final archivedReview in history)
                        if (archivedReview is Map)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _RatingSummary(
                                    rating:
                                        (archivedReview['rating'] as num?)
                                            ?.toDouble() ??
                                        0,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _valueOr(
                                      archivedReview['comment'],
                                      'Không có lời nhận xét.',
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Từ chối lúc: ${_formatDateTime(_dateValue(archivedReview['moderatedAt']))}',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                    if (entry.isArchived) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Bản lưu nội bộ: không hiển thị công khai và không tính vào điểm sao.',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (!entry.isArchived) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Trạng thái kiểm duyệt',
                        ),
                        items: [
                          for (final status in statuses)
                            DropdownMenuItem(
                              value: status.$1,
                              enabled: !(isLocked && status.$1 == 'pending'),
                              child: Text(status.$2),
                            ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() => selectedStatus = value);
                                }
                              },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Khóa chỉnh sửa của người dùng'),
                        subtitle: Text(
                          selectedStatus == 'pending' && !isLocked
                              ? 'Chọn Đã duyệt hoặc Từ chối trước khi khóa.'
                              : 'Người dùng không thể sửa hoặc gửi lại đánh giá này.',
                        ),
                        value: isLocked,
                        onChanged:
                            isSaving ||
                                (selectedStatus == 'pending' && !isLocked)
                            ? null
                            : (value) => setDialogState(() => isLocked = value),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Đóng'),
              ),
              if (!entry.isArchived)
                FilledButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          setDialogState(() => isSaving = true);
                          try {
                            await _adminService
                                .updateDestinationReviewModeration(
                                  submissionId: entry.id,
                                  status: selectedStatus,
                                  isLocked: isLocked,
                                  moderationNote: review['moderationNote']
                                      ?.toString(),
                                );
                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Đã cập nhật trạng thái đánh giá.',
                                ),
                              ),
                            );
                          } catch (error) {
                            if (!dialogContext.mounted) return;
                            setDialogState(() => isSaving = false);
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Không thể cập nhật đánh giá: $error',
                                ),
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Lưu thay đổi'),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 12,
            height: 1.4,
          ),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleReviewLock(_ReviewEntry entry) async {
    final lock = !entry.isLocked;
    await _moderate(
      entry.id,
      () => _adminService.updateDestinationReviewModeration(
        submissionId: entry.id,
        status: entry.data['status'] as String? ?? 'pending',
        isLocked: lock,
        moderationNote: entry.data['moderationNote']?.toString(),
      ),
      lock ? 'Đã khóa chỉnh sửa đánh giá.' : 'Đã mở khóa chỉnh sửa đánh giá.',
    );
  }

  Future<void> _approveReview(String submissionId) async {
    await _moderate(
      submissionId,
      () => _adminService.approveDestinationReview(submissionId),
      'Đã duyệt và công khai đánh giá.',
    );
  }

  Future<void> _rejectReview(String submissionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Từ chối đánh giá?'),
        content: const Text(
          'Đánh giá sẽ không xuất hiện công khai hoặc được tính vào điểm sao. Bản lưu nội bộ vẫn được giữ cho quản trị viên.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Từ chối đánh giá'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _moderate(
      submissionId,
      () => _adminService.rejectDestinationReview(submissionId),
      'Đã từ chối và lưu đánh giá vào phản hồi tiêu cực.',
    );
  }

  Future<void> _moderate(
    String submissionId,
    Future<void> Function() action,
    String successMessage,
  ) async {
    setState(() => _processingReviews.add(submissionId));
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xử lý đánh giá: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _processingReviews.remove(submissionId));
      }
    }
  }

  static DateTime? _submissionDate(Map<String, dynamic> review) {
    return _dateValue(
      review['submittedAt'] ?? review['createdAt'] ?? review['archivedAt'],
    );
  }

  static DateTime? _dateValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static String _formatDateTime(DateTime? date) {
    return date == null
        ? 'Chưa xác định'
        : DateFormat('dd/MM/yyyy HH:mm').format(date);
  }

  static String _valueOr(Object? value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}

class _ReviewEntry {
  final String id;
  final Map<String, dynamic> data;
  final bool isArchived;

  const _ReviewEntry({
    required this.id,
    required this.data,
    this.isArchived = false,
  });

  bool get isLocked => data['isLocked'] == true;

  String get status =>
      isArchived ? 'rejected' : data['status'] as String? ?? 'pending';
}

class _ReviewStatusChip extends StatelessWidget {
  final String status;
  final bool isLocked;

  const _ReviewStatusChip({required this.status, this.isLocked = false});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'approved' => ('Đã duyệt', const Color(0xFF059669)),
      'rejected' => ('Từ chối', const Color(0xFFDC2626)),
      _ => ('Chờ duyệt', const Color(0xFFD97706)),
    };
    final displayLabel = isLocked ? '$label · Đã khóa' : label;
    final displayColor = isLocked ? const Color(0xFF2563EB) : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: displayColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        displayLabel,
        style: TextStyle(
          color: displayColor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _RatingSummary extends StatelessWidget {
  final double rating;

  const _RatingSummary({required this.rating});

  @override
  Widget build(BuildContext context) {
    final formattedRating = rating.toStringAsFixed(
      rating == rating.roundToDouble() ? 0 : 1,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < 5; index++)
          Icon(
            index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
            color: Colors.amber.shade700,
            size: 18,
          ),
        const SizedBox(width: 6),
        Text(
          '$formattedRating/5',
          style: const TextStyle(
            color: Color(0xFF334155),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
