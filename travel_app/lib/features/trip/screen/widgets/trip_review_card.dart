import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/context_l10n.dart';
import '../../../../core/extensions/context_snackbar.dart';
import '../../../../core/extensions/context_theme.dart';
import '../../../../core/services/review_service.dart';
import '../../../discovery/providers/review_controller.dart';

class TripReviewCard extends ConsumerStatefulWidget {
  final String tripId;
  final bool autoOpen;

  const TripReviewCard({
    super.key,
    required this.tripId,
    this.autoOpen = false,
  });

  @override
  ConsumerState<TripReviewCard> createState() => _TripReviewCardState();
}

class _TripReviewCardState extends ConsumerState<TripReviewCard> {
  late Future<String?> _destinationIdFuture;
  bool _autoOpenHandled = false;

  @override
  void initState() {
    super.initState();
    _destinationIdFuture = ReviewService().findDestinationIdForTrip(
      widget.tripId,
    );
  }

  @override
  void didUpdateWidget(covariant TripReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripId != widget.tripId) {
      _destinationIdFuture = ReviewService().findDestinationIdForTrip(
        widget.tripId,
      );
      _autoOpenHandled = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _destinationIdFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ReviewMessageCard(
            message: context.l10n.trip_review_load_failed,
            isError: true,
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            margin: EdgeInsets.only(top: 12),
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          );
        }

        final destinationId = snapshot.data;
        if (destinationId == null) {
          return _ReviewMessageCard(
            message: context.l10n.trip_review_destination_not_found,
            isError: false,
          );
        }

        if (widget.autoOpen && !_autoOpenHandled) {
          _autoOpenHandled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Scrollable.ensureVisible(
              context,
              duration: const Duration(milliseconds: 350),
              alignment: 0.2,
            );
          });
        }

        return _DestinationReviewForm(
          key: ValueKey(destinationId),
          destinationId: destinationId,
          tripId: widget.tripId,
        );
      },
    );
  }
}

class _DestinationReviewForm extends ConsumerStatefulWidget {
  final String destinationId;
  final String tripId;

  const _DestinationReviewForm({
    super.key,
    required this.destinationId,
    required this.tripId,
  });

  @override
  ConsumerState<_DestinationReviewForm> createState() =>
      _DestinationReviewFormState();
}

class _DestinationReviewFormState
    extends ConsumerState<_DestinationReviewForm> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _syncReviewControllerAfterBuild(String comment) {
    if (_commentController.text == comment) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _commentController.text == comment) return;
      _commentController.value = TextEditingValue(
        text: comment,
        selection: TextSelection.collapsed(offset: comment.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reviewAsync = ref.watch(
      reviewControllerProvider(widget.destinationId),
    );

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.trip_review_title,
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.trip_review_prompt,
              style: context.text.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            reviewAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (error, _) => Text(
                context.l10n.error_occurred(error.toString()),
                style: TextStyle(color: colors.error),
              ),
              data: (state) {
                if (!state.isSubmitting) {
                  _syncReviewControllerAfterBuild(state.comment);
                }

                final statusMessage = switch (state.moderationStatus) {
                  'pending' => context.l10n.trip_review_pending,
                  'approved' => context.l10n.trip_review_approved,
                  'rejected' => context.l10n.trip_review_rejected,
                  _ => null,
                };
                final notifier = ref.read(
                  reviewControllerProvider(widget.destinationId).notifier,
                );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (statusMessage != null) ...[
                      _ModerationStatus(message: statusMessage),
                      const SizedBox(height: 8),
                    ],
                    if (state.isLocked) ...[
                      _ModerationStatus(
                        message: context.l10n.trip_review_locked,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        5,
                        (index) => IconButton(
                          tooltip: '${index + 1}/5',
                          onPressed: state.isSubmitting || state.isLocked
                              ? null
                              : () => notifier.updateRating(
                                  (index + 1).toDouble(),
                                ),
                          icon: Icon(
                            index < state.rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: Colors.amber,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                    TextField(
                      controller: _commentController,
                      maxLines: 3,
                      maxLength: 1000,
                      enabled: !state.isSubmitting && !state.isLocked,
                      onChanged: notifier.updateComment,
                      decoration: InputDecoration(
                        hintText: context.l10n.trip_review_comment_hint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed:
                            state.rating == 0 ||
                                state.isSubmitting ||
                                state.isLocked
                            ? null
                            : () => notifier.submitReview(
                                tripId: widget.tripId,
                                onSuccess: (message) {
                                  context.showSuccessSnack(message);
                                },
                                onError: context.showErrorSnack,
                              ),
                        child: state.isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                state.isUpdate
                                    ? context.l10n.update_review
                                    : context.l10n.send_review,
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ModerationStatus extends StatelessWidget {
  final String message;

  const _ModerationStatus({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(color: context.colors.onPrimaryContainer),
      ),
    );
  }
}

class _ReviewMessageCard extends StatelessWidget {
  final String message;
  final bool isError;

  const _ReviewMessageCard({required this.message, required this.isError});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: TextStyle(
            color: isError ? context.colors.error : context.colors.onSurface,
          ),
        ),
      ),
    );
  }
}
