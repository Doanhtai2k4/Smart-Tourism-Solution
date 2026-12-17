import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class BudgetCard extends StatelessWidget {
  final String budget;
  final String? budgetType;
  final String? destination;
  final DateTime? startDate;
  final DateTime? endDate;

  const BudgetCard({
    super.key,
    required this.budget,
    this.budgetType,
    this.destination,
    this.startDate,
    this.endDate,
  });

  String _formatBudget(String budgetStr) {
    final cleanStr = budgetStr.replaceAll(RegExp(r'[^0-9.]'), '');
    final value = double.tryParse(cleanStr);
    if (value != null) {
      return NumberFormat.currency(
        locale: 'vi_VN',
        symbol: '₫',
        decimalDigits: 0,
      ).format(value);
    }
    return budgetStr;
  }

  String _formatDates() {
    if (startDate == null || endDate == null) return 'Chưa có ngày';
    final formatter = DateFormat('dd/MM/yyyy');
    return '${formatter.format(startDate!)} – ${formatter.format(endDate!)}';
  }

  @override
  Widget build(BuildContext context) {
    final isDaily = budgetType?.toLowerCase().contains('day') ?? false;
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFF4F8FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCE8F5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF174A7E).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F1FF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.explore_outlined,
                  color: colors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  'Tổng quan chuyến đi',
                  style: GoogleFonts.beVietnamPro(
                    color: const Color(0xFF19324D),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            'ĐIỂM ĐẾN',
            style: GoogleFonts.beVietnamPro(
              color: const Color(0xFF718096),
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            destination?.trim().isNotEmpty == true
                ? destination!.trim()
                : 'Chưa xác định',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.beVietnamPro(
              color: const Color(0xFF172B4D),
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 13),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF5FC),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  size: 19,
                  color: Color(0xFF3977B8),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Thời gian',
                        style: GoogleFonts.beVietnamPro(
                          color: const Color(0xFF718096),
                          fontSize: 10,
                        ),
                      ),
                      Text(
                        _formatDates(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          color: const Color(0xFF263B53),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFE3EAF2)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ngân sách dự kiến',
                      style: GoogleFonts.beVietnamPro(
                        color: const Color(0xFF718096),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatBudget(budget),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.beVietnamPro(
                        color: const Color(0xFF19324D),
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F1FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isDaily
                          ? Icons.today_outlined
                          : Icons.account_balance_wallet_outlined,
                      size: 15,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isDaily ? 'Mỗi ngày' : 'Cả chuyến',
                      style: GoogleFonts.beVietnamPro(
                        color: colors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
