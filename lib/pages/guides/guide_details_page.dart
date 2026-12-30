import 'package:flutter/material.dart';
import '../../l10n/l10n_context.dart';
import '../../models/guide.dart';
import '../../models/guide_profile.dart';
import '../../models/review.dart';
import '../../models/tour_package.dart';
import '../../models/booking.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/firestore_service.dart';
import '../../services/guide_service.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/guides/tour_booking_payment_dialog.dart';
import '../../widgets/rating_review_section.dart';
import '../../widgets/snackbar_helper.dart';
import '../chat/chat_page.dart';
import 'my_guide_bookings_page.dart';

class GuideDetailsPage extends StatefulWidget {
  final Guide? guide;
  final GuideProfile? profile;

  const GuideDetailsPage({super.key, this.guide, this.profile});

  @override
  State<GuideDetailsPage> createState() => _GuideDetailsPageState();
}

class _GuideDetailsPageState extends State<GuideDetailsPage> {
  final GuideService _guides = GuideService();
  final AuthService _auth = AuthService();
  Guide? _resolvedGuide;
  List<TourPackage> _tours = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTours();
  }

  Future<void> _loadTours() async {
    final idsToQuery = <String>{};
    if (widget.guide != null && widget.guide!.id.isNotEmpty) {
      idsToQuery.add(widget.guide!.id);
    }
    if (widget.profile != null && widget.profile!.userId.isNotEmpty) {
      idsToQuery.add(widget.profile!.userId);
      final resolved = await _guides.getGuideByUserId(widget.profile!.userId);
      if (resolved != null) {
        _resolvedGuide = resolved;
        if (resolved.id.isNotEmpty) idsToQuery.add(resolved.id);
      }
    }

    if (idsToQuery.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final seenIds = <String>{};
    final combined = <TourPackage>[];
    for (final id in idsToQuery) {
      final list = await _guides.fetchToursForGuide(id);
      for (final t in list) {
        if (t.isActive && seenIds.add(t.id)) {
          combined.add(t);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _tours = combined;
      _loading = false;
    });
  }

  String get guideName {
    if (widget.profile != null) return widget.profile!.publicName;
    if (widget.guide != null) return widget.guide!.name;
    return context.l10n.tgGuide;
  }

  String get guideId {
    if (widget.guide != null) return widget.guide!.id;
    if (_resolvedGuide != null && _resolvedGuide!.id.isNotEmpty) {
      return _resolvedGuide!.id;
    }
    if (widget.profile != null) return widget.profile!.userId;
    return '';
  }

  String get guideUserId {
    if (widget.guide != null) return widget.guide!.userId;
    if (widget.profile != null) return widget.profile!.userId;
    return '';
  }

  double get baseRate {
    if (widget.profile != null) {
      return (widget.profile!.pricing['amount'] as num?)?.toDouble() ?? 0.0;
    }
    if (widget.guide != null) return widget.guide!.price;
    return 0.0;
  }

  Future<void> _messageGuide() async {
    final user = _auth.currentUser;
    if (user == null) {
      SnackbarHelper.show(context, context.l10n.tgLoginToMessage);
      return;
    }
    final target = guideUserId.isNotEmpty ? guideUserId : guideId;
    final conv = await ChatService().getOrCreateConversation(
      currentUserId: user.uid,
      currentUserName: user.displayName ?? context.l10n.roleTourist,
      currentUserRole: 'tourist',
      otherUserId: target,
      otherUserName: guideName,
      otherUserRole: 'tour_guide',
      channelType: 'guide_tourist',
    );
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatPage(
          chatId: conv.id,
          otherUserId: target,
          otherUserName: guideName,
          otherUserRole: 'tour_guide',
          channelType: 'guide_tourist',
        ),
      ),
    );
  }

  Future<void> _bookTour(TourPackage tour) {
    return _showBookingDialog(
      dialogTitle: context.l10n.tgBookTour(tour.name),
      tourId: tour.id,
      defaultTourName: tour.name,
      unitPrice: tour.price,
      durationHours: tour.durationHours,
    );
  }

  Future<void> _bookCustomTour() {
    final services = widget.profile?.services ?? const [];
    final defaultTitle = services.isNotEmpty
        ? services.first
        : context.l10n.tgCustomTour(guideName);
    return _showBookingDialog(
      dialogTitle: context.l10n.tgHireGuide(guideName),
      tourId: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      defaultTourName: defaultTitle,
      unitPrice: baseRate,
      durationHours: 4.0,
      serviceOptions: services,
    );
  }

  Future<void> _showBookingDialog({
    required String dialogTitle,
    required String tourId,
    required String defaultTourName,
    required double unitPrice,
    double durationHours = 4.0,
    List<String> serviceOptions = const [],
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      SnackbarHelper.show(context, context.l10n.tgLoginToBook);
      return;
    }

    DateTime tourDate = DateTime.now().add(const Duration(days: 1));
    int participants = 1;
    String selectedTourName = defaultTourName;
    final notesCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialog) {
            return AlertDialog(
              title: Text(dialogTitle),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (serviceOptions.length > 1) ...[
                      DropdownButtonFormField<String>(
                        initialValue: selectedTourName,
                        decoration: InputDecoration(labelText: context.l10n.tgServiceType),
                        items: serviceOptions
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialog(() => selectedTourName = v);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n.tgTourDate),
                      subtitle: Text('${tourDate.day}/${tourDate.month}/${tourDate.year}'),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: tourDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) setDialog(() => tourDate = picked);
                      },
                    ),
                    Row(
                      children: [
                        Text(context.l10n.tgParticipants),
                        const Spacer(),
                        IconButton(
                          onPressed: participants > 1 ? () => setDialog(() => participants--) : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('$participants'),
                        IconButton(
                          onPressed: () => setDialog(() => participants++),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(labelText: context.l10n.tgMeetingNotes),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      unitPrice > 0
                          ? context.l10n.tgEstimatedTotal((unitPrice * participants).toStringAsFixed(0))
                          : context.l10n.tgPriceAgree,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.commonCancel)),
                ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.l10n.tgSendRequest)),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final l10n = context.l10n;
    try {
      if (widget.profile != null && _resolvedGuide == null && widget.profile!.userId.isNotEmpty) {
        _resolvedGuide = await _guides.getGuideByUserId(widget.profile!.userId);
      }
      final profile = await FirestoreService().getUserProfileModel(user.uid);
      await _guides.createBooking(
        Booking(
          id: '',
          touristId: user.uid,
          guideId: guideId,
          tourId: tourId,
          bookingDate: DateTime.now(),
          tourDate: tourDate,
          numberOfParticipants: participants,
          totalAmount: unitPrice * participants,
          status: 'pending',
          touristName: profile.name.isNotEmpty ? profile.name : (user.displayName ?? l10n.roleTourist),
          touristEmail: profile.email.isNotEmpty ? profile.email : (user.email ?? ''),
          touristPhone: profile.phone,
          guideName: guideName,
          tourName: selectedTourName,
          notes: notesCtrl.text.trim(),
          tourDurationHours: durationHours,
        ),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.tgRequestSent),
          content: Text(
            context.l10n.tgRequestSentBody(selectedTourName, guideName),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.tgStayHere),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MyGuideBookingsPage()),
                );
              },
              child: Text(context.l10n.bookingGuideTitle),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) SnackbarHelper.show(context, context.l10n.tgCouldNotSend('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final usingProfile = widget.profile != null;
    return AppScaffold(
      title: guideName,
      actions: [
        IconButton(
          icon: const Icon(Icons.chat_bubble_outline),
          tooltip: context.l10n.bookingGuideMessage,
          onPressed: _messageGuide,
        ),
      ],
      body: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (usingProfile && widget.profile!.hasPhoto) ...[
                    Center(
                      child: CircleAvatar(
                        radius: 50,
                        backgroundImage: NetworkImage(widget.profile!.profileImageUrl!),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(guideName, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  if (usingProfile) ...[
                    Text('${widget.profile!.experienceLabelL10n(context.l10n)} • ${widget.profile!.pricingLabelL10n(context.l10n)}'),
                    if (widget.profile!.rating > 0)
                      Text(context.l10n.tgRatingValue(widget.profile!.ratingLabelL10n(context.l10n))),
                    const SizedBox(height: 10),
                    Text(widget.profile!.bio.isEmpty ? context.l10n.tgNotAddedBio : widget.profile!.bio),
                    const SizedBox(height: 12),
                    Text(context.l10n.tgLanguages(widget.profile!.languagesLabelL10n(context.l10n))),
                    Text(context.l10n.tgSpecialties(widget.profile!.specialtiesLabelL10n(context.l10n))),
                    const SizedBox(height: 8),
                    Text(context.l10n.tgServices(widget.profile!.services.join(", "))),
                    const SizedBox(height: 8),
                    Text(context.l10n.tgAvailability(widget.profile!.availabilityLabelL10n(context.l10n)), style: TextStyle(color: Colors.green.shade800)),
                  ] else if (widget.guide != null) ...[
                    Text('${context.l10n.tgYearsExpInline(widget.guide!.experienceYears)} • ${widget.guide!.formattedPriceL10n(context.l10n)}'),
                    if (widget.guide!.rating > 0) Text(context.l10n.tgRatingReviews(widget.guide!.rating.toStringAsFixed(1), widget.guide!.reviewCount)),
                    const SizedBox(height: 10),
                    Text(widget.guide!.bio.isEmpty ? context.l10n.tgNotAddedBio : widget.guide!.bio),
                    const SizedBox(height: 12),
                    Text(context.l10n.tgLanguages(widget.guide!.languagesLabel)),
                    Text(context.l10n.tgQualifications(widget.guide!.qualificationsLabelL10n(context.l10n))),
                    const SizedBox(height: 8),
                    Text(context.l10n.tgAvailability(widget.guide!.availabilitySummaryL10n(context.l10n)), style: TextStyle(color: Colors.green.shade800)),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _messageGuide,
                          icon: const Icon(Icons.chat_bubble_outline, size: 18),
                          label: Text(context.l10n.bookingGuideMessage),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _bookCustomTour,
                          icon: const Icon(Icons.event_available, size: 18),
                          label: Text(context.l10n.tgRequestTour),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_auth.currentUser != null) _buildLiveMyBookingsSection(_auth.currentUser!.uid),
          if (widget.guide != null || widget.profile != null) ...[
            const SizedBox(height: 12),
            Text(context.l10n.tgTourServices, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
            else if (_tours.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.tgNoPackages,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.tgCustomHint(guideName),
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._tours.map(
                (t) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text('${t.durationLabel} • ${t.language} • ${t.formattedPrice}'),
                        if (t.description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(t.description),
                        ],
                        const SizedBox(height: 6),
                        Text(context.l10n.tgAttractions(t.attractionsLabel), style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: () => _bookTour(t),
                            child: Text(context.l10n.tgRequestBooking),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 20),
          RatingReviewSection(
            targetType: ReviewTargetType.guide,
            targetId: guideId.isNotEmpty ? guideId : guideUserId,
            secondaryTargetId: guideUserId.isNotEmpty && guideUserId != guideId ? guideUserId : null,
            targetName: guideName,
            fallbackRating: widget.profile?.rating ?? widget.guide?.rating ?? 0.0,
            fallbackReviewCount: widget.profile?.reviewCount ?? widget.guide?.reviewCount ?? 0,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLiveMyBookingsSection(String touristUid) {
    final guideIds = <String>{
      if (guideId.isNotEmpty) guideId,
      if (guideUserId.isNotEmpty) guideUserId,
    };
    return StreamBuilder<List<Booking>>(
      stream: _guides.getTouristBookingsStream(touristUid),
      builder: (context, snapshot) {
        final mine = (snapshot.data ?? [])
            .where((b) => guideIds.contains(b.guideId) && !b.isCancelled)
            .toList();
        if (mine.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            Text(context.l10n.tgYourBookings, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            ...mine.map((b) {
              final statusText = b.isAwaitingPayment
                  ? context.l10n.tgStatusAccepted
                  : b.isConfirmed && b.isPaid && !b.qrUsed
                      ? context.l10n.tgStatusPaid
                      : (b.isCompleted || b.qrUsed)
                          ? context.l10n.tgStatusCompleted
                          : context.l10n.tgStatusPending;
              return Card(
                color: b.isAwaitingPayment ? Colors.deepOrange.shade50 : Colors.green.shade50,
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.tourName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(
                        '$statusText • ${b.formattedTourDate} • ${b.formattedTotal}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade800),
                      ),
                      const SizedBox(height: 8),
                      if (b.isAwaitingPayment)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange.shade700,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => TourBookingPaymentDialog.payAndShowQr(context, b),
                          icon: const Icon(Icons.payment_rounded, size: 18),
                          label: Text(context.l10n.bookingPayNowAmount(b.formattedTotal)),
                        )
                      else if (b.isPaid && (b.isConfirmed || b.isCompleted || b.qrUsed))
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: b.qrUsed || b.isCompleted ? Colors.grey.shade600 : Colors.green.shade800,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => TourBookingPaymentDialog.showQrTicket(context, b),
                              icon: const Icon(Icons.qr_code_rounded, size: 18),
                              label: Text(b.qrUsed || b.isCompleted ? context.l10n.reservationPassUsed : context.l10n.reservationViewQr),
                            ),
                            if (b.qrUsed || b.isCompleted)
                              OutlinedButton.icon(
                                icon: Icon(
                                  b.hasReview ? Icons.star : Icons.star_rate_rounded,
                                  size: 18,
                                  color: Colors.amber.shade800,
                                ),
                                label: Text(
                                  b.hasReview
                                      ? context.l10n.bookingRated('${b.ratingGiven!.toStringAsFixed(1)} ★')
                                      : context.l10n.bookingRateGuide,
                                ),
                                onPressed: () => RatingReviewSection.showRateDialog(
                                  context,
                                  targetType: ReviewTargetType.guide,
                                  targetId: guideId.isNotEmpty ? guideId : b.guideId,
                                  secondaryTargetId: guideUserId.isNotEmpty ? guideUserId : null,
                                  targetName: guideName,
                                  verifiedBookingId: b.id,
                                  isVerifiedVisit: true,
                                ),
                              ),
                          ],
                        ),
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
