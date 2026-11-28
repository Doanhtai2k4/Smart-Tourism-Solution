import 'package:flutter/material.dart';

import '../../core/extensions/context_l10n.dart';
import '../../core/services/report_service.dart';

class ReportDialog extends StatefulWidget {
  final ReportTargetType targetType;
  final String targetId;
  final String targetName;
  final String? targetSubId;
  final String? targetOwnerId;

  const ReportDialog({
    super.key,
    required this.targetType,
    required this.targetId,
    required this.targetName,
    this.targetSubId,
    this.targetOwnerId,
  });

  static Future<bool> show(
    BuildContext context, {
    required ReportTargetType targetType,
    required String targetId,
    required String targetName,
    String? targetSubId,
    String? targetOwnerId,
  }) async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => ReportDialog(
        targetType: targetType,
        targetId: targetId,
        targetName: targetName,
        targetSubId: targetSubId,
        targetOwnerId: targetOwnerId,
      ),
    );

    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.reportSubmitted)));
    }
    return submitted ?? false;
  }

  @override
  State<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<ReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _reportService = ReportService();
  String _reasonCode = 'incorrect_info';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reasons = <String, String>{
      'incorrect_info': l10n.reportReasonIncorrectInfo,
      'inappropriate_content': l10n.reportReasonInappropriate,
      'safety_concern': l10n.reportReasonSafety,
      'spam': l10n.reportReasonSpam,
      'other': l10n.reportReasonOther,
    };

    return AlertDialog(
      title: Text(l10n.reportItemTitle),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.targetName,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _reasonCode,
                decoration: InputDecoration(labelText: l10n.reportReasonLabel),
                items: reasons.entries
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _reasonCode = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                enabled: !_isSubmitting,
                maxLength: 1000,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: l10n.reportDescriptionLabel,
                  hintText: l10n.reportDescriptionHint,
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.reportDescriptionRequired;
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.submitReport),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final l10n = context.l10n;
    final reasonLabels = <String, String>{
      'incorrect_info': l10n.reportReasonIncorrectInfo,
      'inappropriate_content': l10n.reportReasonInappropriate,
      'safety_concern': l10n.reportReasonSafety,
      'spam': l10n.reportReasonSpam,
      'other': l10n.reportReasonOther,
    };

    setState(() => _isSubmitting = true);
    try {
      await _reportService.submitReport(
        targetType: widget.targetType,
        targetId: widget.targetId,
        targetName: widget.targetName,
        targetSubId: widget.targetSubId,
        targetOwnerId: widget.targetOwnerId,
        reasonCode: _reasonCode,
        reasonLabel: reasonLabels[_reasonCode]!,
        description: _descriptionController.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.reportSubmitFailed(error.toString()))),
      );
    }
  }
}
