import 'package:flutter/material.dart';
import '../models/review.dart';
import '../services/auth_service.dart';
import '../services/review_service.dart';
import '../theme/ethio_theme.dart';
import 'snackbar_helper.dart';

class RatingReviewSection extends StatelessWidget {
  final ReviewTargetType targetType;
  final String targetId;
  final String? secondaryTargetId;
  final String targetName;
  final double fallbackRating;
  final int fallbackReviewCount;
  final Stream<List<Review>>? reviewsStreamOverride;
  final String? currentUserIdOverride;

  const RatingReviewSection({
    super.key,
    required this.targetType,
    required this.targetId,
    this.secondaryTargetId,
    required this.targetName,
    this.fallbackRating = 0.0,
    this.fallbackReviewCount = 0,
    this.reviewsStreamOverride,
    this.currentUserIdOverride,
  });

  static String ratingDescriptor(int stars) => switch (stars) {
        1 => 'Poor',
        2 => 'Fair',
        3 => 'Good',
        4 => 'Very Good',
        _ => 'Excellent',
      };

  static Future<bool> showRateDialog(
    BuildContext context, {
    required ReviewTargetType targetType,
    required String targetId,
    String? secondaryTargetId,
    required String targetName,
    Review? existingReview,
    String? verifiedBookingId,
    bool isVerifiedVisit = false,
  }) async {
    final auth = AuthService();
    final user = auth.currentUser;
    if (user == null) {
      SnackbarHelper.show(
        context,
        'Please sign in to submit a rating and review.',
      );
      return false;
    }

    int selectedStars = (existingReview?.rating ?? 5.0).round().clamp(1, 5);
    final commentCtrl = TextEditingController(text: existingReview?.comment ?? '');
    bool submitting = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      existingReview != null
                          ? 'Update Your Rating'
                          : 'Rate ${targetType.displayLabel}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      targetName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: EthioColors.forest,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) {
                        final starVal = i + 1;
                        final active = starVal <= selectedStars;
                        return IconButton(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          constraints: const BoxConstraints(),
                          iconSize: 36,
                          onPressed: submitting
                              ? null
                              : () => setDialog(() => selectedStars = starVal),
                          icon: Icon(
                            active ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: active ? Colors.amber : Colors.grey.shade400,
                          ),
                        );
                      }),
                    ),
                    Center(
                      child: Text(
                        '$selectedStars / 5 — ${ratingDescriptor(selectedStars)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: commentCtrl,
                      maxLines: 3,
                      enabled: !submitting,
                      decoration: InputDecoration(
                        labelText: 'Share your experience',
                        hintText: 'What did you enjoy about $targetName?',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: submitting ? null : () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EthioColors.forest,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: submitting
                      ? null
                      : () async {
                          setDialog(() => submitting = true);
                          try {
                            await ReviewService().submitReview(
                              targetType: targetType,
                              targetId: targetId,
                              secondaryTargetId: secondaryTargetId,
                              targetName: targetName,
                              userId: user.uid,
                              userName: (user.displayName?.trim().isNotEmpty ?? false)
                                  ? user.displayName!.trim()
                                  : (user.email?.split('@').first ?? 'Traveler'),
                              rating: selectedStars.toDouble(),
                              comment: commentCtrl.text,
                              verifiedBookingId: verifiedBookingId ?? existingReview?.verifiedBookingId,
                              isVerifiedVisit: isVerifiedVisit || (existingReview?.isVerifiedVisit ?? false),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } catch (e) {
                            setDialog(() => submitting = false);
                            if (ctx.mounted) {
                              SnackbarHelper.show(ctx, 'Could not submit review: $e');
                            }
                          }
                        },
                  child: submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(existingReview != null ? 'Update Review' : 'Submit Review'),
                ),
              ],
            );
          },
        );
      },
    );

    commentCtrl.dispose();
    if (saved == true && context.mounted) {
      SnackbarHelper.show(
        context,
        'Thank you! Your rating for $targetName has been saved.',
      );
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final stream = reviewsStreamOverride ??
        ReviewService().getReviewsStream(
          targetType: targetType,
          targetId: targetId,
          secondaryTargetId: secondaryTargetId,
        );
    final currentUid = currentUserIdOverride ?? AuthService().currentUser?.uid;

    return StreamBuilder<List<Review>>(
      stream: stream,
      builder: (context, snapshot) {
        final reviews = snapshot.data ?? const <Review>[];
        final summary = ReviewService.calculateSummary(
          reviews,
          fallbackRating: fallbackRating,
          fallbackCount: fallbackReviewCount,
        );

        Review? myReview;
        if (currentUid != null) {
          for (final r in reviews) {
            if (r.userId == currentUid) {
              myReview = r;
              break;
            }
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ratings & Reviews',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: EthioColors.charcoal,
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EthioColors.forest,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: targetId.isEmpty
                      ? null
                      : () => showRateDialog(
                            context,
                            targetType: targetType,
                            targetId: targetId,
                            secondaryTargetId: secondaryTargetId,
                            targetName: targetName,
                            existingReview: myReview,
                          ),
                  icon: Icon(
                    myReview != null ? Icons.edit_outlined : Icons.star_rate_rounded,
                    size: 18,
                  ),
                  label: Text(
                    myReview != null ? 'Edit Rating' : 'Rate & Review',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Summary + Star Breakdown Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: EthioColors.divider),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Column(
                      children: [
                        Text(
                          summary.formattedRating,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: EthioColors.charcoal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        _StarRow(rating: summary.averageRating, size: 15),
                        const SizedBox(height: 4),
                        Text(
                          summary.reviewCount == 0
                              ? 'No reviews yet'
                              : '${summary.reviewCount} review${summary.reviewCount == 1 ? '' : 's'}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11.5, color: EthioColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [5, 4, 3, 2, 1].map((star) {
                        final count = summary.starCounts[star] ?? 0;
                        final ratio = reviews.isEmpty ? 0.0 : count / reviews.length;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1.5),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 14,
                                child: Text(
                                  '$star',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                ),
                              ),
                              const Icon(Icons.star, size: 11, color: Colors.amber),
                              const SizedBox(width: 6),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 6,
                                    backgroundColor: Colors.grey.shade200,
                                    color: Colors.amber.shade600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 18,
                                child: Text(
                                  '$count',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(fontSize: 10.5, color: EthioColors.muted),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            if (reviews.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: EthioColors.cream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: EthioColors.divider),
                ),
                child: Text(
                  'Be the first traveler to share a rating & review for $targetName.',
                  style: const TextStyle(fontSize: 12.5, color: EthioColors.muted),
                ),
              )
            else
              ...reviews.take(10).map((r) {
                final isOwn = currentUid != null && r.userId == currentUid;
                final dateStr = '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}';
                final initial = r.userName.trim().isNotEmpty
                    ? r.userName.trim()[0].toUpperCase()
                    : 'T';
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0.5,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: EthioColors.forest.withValues(alpha: 0.12),
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: EthioColors.forest,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          r.userName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                        ),
                                      ),
                                      if (r.isVerifiedVisit) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Verified',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green.shade800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      _StarRow(rating: r.rating, size: 13),
                                      const SizedBox(width: 6),
                                      Text(
                                        dateStr,
                                        style: const TextStyle(fontSize: 11, color: EthioColors.muted),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (isOwn)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                tooltip: 'Delete review',
                                onPressed: () async {
                                  await ReviewService().deleteReview(
                                    review: r,
                                    secondaryTargetId: secondaryTargetId,
                                  );
                                  if (context.mounted) {
                                    SnackbarHelper.show(context, 'Your review was deleted.');
                                  }
                                },
                              ),
                          ],
                        ),
                        if (r.comment.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            r.comment,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: EthioColors.charcoal,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _StarRow extends StatelessWidget {
  final double rating;
  final double size;

  const _StarRow({required this.rating, required this.size});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final pos = index + 1;
        IconData icon;
        if (rating >= pos - 0.25) {
          icon = Icons.star_rounded;
        } else if (rating >= pos - 0.75) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return Icon(icon, size: size, color: Colors.amber);
      }),
    );
  }
}
