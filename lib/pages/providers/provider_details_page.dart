import 'package:flutter/material.dart';
import '../../l10n/l10n_context.dart';
import '../../models/service_provider.dart';
import '../../models/provider_service.dart';
import '../../models/review.dart';
import '../../services/service_provider_service.dart';
import '../../services/review_service.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/rating_review_section.dart';
import '../../widgets/snackbar_helper.dart';
import '../map_picker.dart';
import '../navigation/route_preview_page.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/journey_preference_service.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../chat/chat_page.dart';
import '../booking/booking_payment_flow_page.dart';

class ProviderDetailsPage extends StatefulWidget {
  final ServiceProvider provider;

  const ProviderDetailsPage({super.key, required this.provider});

  @override
  State<ProviderDetailsPage> createState() => _ProviderDetailsPageState();
}

class _ProviderDetailsPageState extends State<ProviderDetailsPage> {
  final ServiceProviderService _service = ServiceProviderService();
  final AuthService _auth = AuthService();
  final ChatService _chatService = ChatService();

  bool _loadingServices = true;
  List<ProviderService> _services = [];
  final Set<String> _selectedServiceIds = {};

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    final list = await _service.fetchServicesForProvider(widget.provider.id);
    if (mounted) {
      setState(() {
        _services = list;
        _loadingServices = false;
      });
    }
  }

  void _openDirections() {
    final p = widget.provider;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoutePreviewPage(
          customDestination: LatLng(p.latitude, p.longitude),
          destinationTitle: p.businessName,
          contextMode: JourneyPreferenceService.instance.isGuidedMode
              ? JourneyContext.guidedJourney
              : JourneyContext.arDiscovery,
        ),
      ),
    );
  }

  Future<void> _messageProvider() async {
    final user = _auth.currentUser;
    if (user == null) {
      SnackbarHelper.show(context, context.l10n.providerLoginToMessage);
      return;
    }

    final targetUserId = widget.provider.userId.isNotEmpty ? widget.provider.userId : widget.provider.id;

    final conv = await _chatService.getOrCreateConversation(
      currentUserId: user.uid,
      currentUserName: user.displayName ?? context.l10n.touristUser,
      currentUserRole: 'tourist',
      otherUserId: targetUserId,
      otherUserName: widget.provider.businessName,
      otherUserRole: 'provider',
      channelType: 'provider_tourist',
    );

    if (mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatPage(
            chatId: conv.id,
            otherUserId: targetUserId,
            otherUserName: widget.provider.businessName,
            otherUserRole: 'provider',
            channelType: 'provider_tourist',
          ),
        ),
      );
    }
  }

  void _showBookingSheet(
    ProviderService serviceItem, {
    List<ProviderService>? additionalItems,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookingPaymentFlowPage(
          provider: widget.provider,
          serviceItem: serviceItem,
          additionalServiceItems: additionalItems,
        ),
      ),
    );
  }

  void _bookSelectedServices() {
    final selected = _services
        .where((s) => _selectedServiceIds.contains(s.id))
        .toList();
    if (selected.isEmpty) return;
    _showBookingSheet(
      selected.first,
      additionalItems: selected.skip(1).toList(),
    );
  }

  void _toggleServiceSelection(ProviderService item) {
    setState(() {
      if (_selectedServiceIds.contains(item.id)) {
        _selectedServiceIds.remove(item.id);
      } else {
        _selectedServiceIds.add(item.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;

    return AppScaffold(
      title: p.businessName,
      actions: [
        IconButton(
          icon: const Icon(Icons.chat_bubble_outline),
          tooltip: context.l10n.reservationMessageProvider,
          onPressed: _messageProvider,
        ),
        IconButton(
          icon: const Icon(Icons.directions),
          tooltip: context.l10n.landmarkGetDirections,
          onPressed: _openDirections,
        ),
      ],
      body: Column(
        children: [
          Expanded(
            child: ListView(
        children: [
          if (p.images.isNotEmpty) ...[
            SizedBox(
              height: 180,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: p.images.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      p.images[idx],
                      width: 280,
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 280,
                        height: 180,
                        color: Colors.teal.shade50,
                        child: Icon(Icons.broken_image, color: Colors.teal.shade300, size: 40),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          // Header Card
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.teal.shade50,
                        child: Text(p.typeIcon, style: const TextStyle(fontSize: 32)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.businessName,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${p.typeDisplayName} • ${p.priceRange}',
                              style: TextStyle(color: Colors.teal.shade800, fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      StreamBuilder<List<Review>>(
                        stream: ReviewService().getReviewsStream(
                          targetType: ReviewTargetType.service,
                          targetId: p.id,
                        ),
                        builder: (context, snapshot) {
                          final summary = ReviewService.calculateSummary(
                            snapshot.data ?? const <Review>[],
                            fallbackRating: p.rating,
                            fallbackCount: p.reviewCount,
                          );
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.amber.shade300),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star, size: 16, color: Colors.amber),
                                const SizedBox(width: 4),
                                Text(
                                  '${summary.averageRating.toStringAsFixed(1)} (${summary.reviewCount})',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    p.description,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade800, height: 1.4),
                  ),
                  const Divider(height: 24),
                  // Location & Contact Info
                  _buildInfoRow(Icons.location_on, '${p.address}, ${p.city}'),
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.phone, p.phone.isNotEmpty ? p.phone : context.l10n.providerContactInApp),
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.access_time, context.l10n.providerOpeningHours(p.openingHours)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.teal.shade800,
                          side: BorderSide(color: Colors.teal.shade400),
                        ),
                        icon: const Icon(Icons.map, size: 16),
                        label: Text(context.l10n.viewOnMap),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MapPickerPage(
                                initialPosition: LatLng(p.latitude, p.longitude),
                                readOnly: true,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal.shade700,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.directions, size: 16),
                        label: Text(context.l10n.providerDirectionsBtn),
                        onPressed: _openDirections,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Facilities Section
          if (p.facilities.isNotEmpty) ...[
            Text(
              context.l10n.providerFacilities,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: p.facilities.map((f) {
                return Chip(
                  avatar: const Icon(Icons.check, size: 16, color: Colors.teal),
                  label: Text(f, style: const TextStyle(fontSize: 12)),
                  backgroundColor: Colors.teal.shade50,
                  side: BorderSide(color: Colors.teal.shade200),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
          ],
          // Available Services / Rooms Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n.providerAvailableServices(
                  p.businessType == "hotel"
                      ? context.l10n.kindRooms
                      : p.businessType == "restaurant"
                          ? context.l10n.kindDining
                          : context.l10n.kindVehicles,
                ),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              if (_services.isNotEmpty)
                Text(
                  context.l10n.providerOptionsCount(_services.length),
                  style: TextStyle(fontSize: 12, color: Colors.teal.shade700, fontWeight: FontWeight.bold),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_loadingServices)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (_services.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.design_services_outlined, color: Colors.grey, size: 36),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.providerNoServices,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.providerNoServicesHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ..._services.map((s) => _buildServiceCard(s)),
          const SizedBox(height: 24),
          RatingReviewSection(
            targetType: ReviewTargetType.service,
            targetId: p.id,
            targetName: p.businessName,
            fallbackRating: p.rating,
            fallbackReviewCount: p.reviewCount,
          ),
          const SizedBox(height: 20),
        ],
            ),
          ),
          if (_selectedServiceIds.isNotEmpty) _buildSelectedBookingBar(),
        ],
      ),
    );
  }

  /// Sticky bottom bar shown when the tourist has ticked one or more
  /// service options — books all selected items in a single payment.
  Widget _buildSelectedBookingBar() {
    final selected = _services
        .where((s) => _selectedServiceIds.contains(s.id))
        .toList();
    final total = selected.fold<double>(0, (sum, s) => sum + s.price);
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.providerSelectedCount(selected.length),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    context.l10n.providerBaseTotal(total.toStringAsFixed(0)),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.shopping_cart_checkout, size: 18),
              label: Text(context.l10n.providerBookSelected, style: const TextStyle(fontWeight: FontWeight.bold)),
              onPressed: _bookSelectedServices,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.teal.shade700),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
        ),
      ],
    );
  }

  Widget _buildServiceCard(ProviderService serviceItem) {
    final isSelected = _selectedServiceIds.contains(serviceItem.id);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? const BorderSide(color: Colors.teal, width: 1.5)
            : BorderSide.none,
      ),
      elevation: isSelected ? 3 : 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _toggleServiceSelection(serviceItem),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Checkbox(
                    value: isSelected,
                    activeColor: Colors.teal.shade700,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (_) => _toggleServiceSelection(serviceItem),
                  ),
                  Expanded(
                    child: Text(
                      serviceItem.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.teal.shade300),
                    ),
                    child: Text(
                      serviceItem.formattedPrice,
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal.shade900, fontSize: 13),
                    ),
                  ),
                ],
              ),
              if (serviceItem.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  serviceItem.description,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.people_outline, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(serviceItem.capacityLabel, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    ),
                    icon: const Icon(Icons.bookmark_add, size: 16),
                    label: Text(context.l10n.providerReserveOnly, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    onPressed: () => _showBookingSheet(serviceItem),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
