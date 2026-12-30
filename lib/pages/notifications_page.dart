import 'package:flutter/material.dart';
import '../l10n/l10n_context.dart';
import '../models/app_notification.dart';
import '../services/auth_service.dart';
import '../services/guide_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_scaffold.dart';
import 'guides/guide_bookings_page.dart';
import 'guides/my_guide_bookings_page.dart';
import 'providers/my_reservations_page.dart';
import 'providers/provider_reservations_page.dart';
import 'tourist_payments_page.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    final user = auth.currentUser;
    final service = NotificationService();

    if (user == null) {
      return AppScaffold(
        title: context.l10n.notificationsTitle,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(context.l10n.notificationsLoginRequired, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      );
    }

    return AppScaffold(
      title: context.l10n.notificationsTitle,
      actions: [
        IconButton(
          icon: const Icon(Icons.done_all),
          tooltip: context.l10n.notificationsMarkAllRead,
          onPressed: () async {
            await service.markAllAsRead(user.uid);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.notificationsAllRead)),
              );
            }
          },
        ),
      ],
      body: StreamBuilder<List<AppNotification>>(
        stream: service.getUserNotificationsStream(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final list = snapshot.data ?? [];

          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.notifications_none, size: 64, color: Colors.teal.shade600),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      context.l10n.notificationsEmptyTitle,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.notificationsEmptyHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final n = list[index];

              IconData icon;
              Color iconColor;
              Color bgColor;

              switch (n.type) {
                case 'payment_success':
                  icon = Icons.account_balance_wallet;
                  iconColor = Colors.green.shade700;
                  bgColor = Colors.green.shade50;
                  break;
                case 'booking_created':
                case 'provider_reservation_created':
                case 'provider_reservation_paid':
                  icon = Icons.event_available;
                  iconColor = Colors.blue.shade700;
                  bgColor = Colors.blue.shade50;
                  break;
                case 'reservation_payment_requested':
                  icon = Icons.payments_outlined;
                  iconColor = Colors.deepOrange.shade700;
                  bgColor = Colors.deepOrange.shade50;
                  break;
                case 'reservation_confirmed':
                case 'reservation_qr_verified':
                  icon = Icons.check_circle;
                  iconColor = Colors.teal.shade700;
                  bgColor = Colors.teal.shade50;
                  break;
                case 'reservation_declined':
                case 'reservation_cancelled':
                  icon = Icons.cancel;
                  iconColor = Colors.red.shade700;
                  bgColor = Colors.red.shade50;
                  break;
                default:
                  icon = Icons.notifications;
                  iconColor = Colors.orange.shade700;
                  bgColor = Colors.orange.shade50;
              }

              return InkWell(
                onTap: () async {
                  if (!n.isRead) {
                    service.markAsRead(n.id);
                  }
                  if (n.type == 'booking_created' || n.type == 'booking_paid') {
                    final guide = await GuideService().getGuideByUserId(user.uid);
                    if (!context.mounted) return;
                    if (guide != null) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => GuideBookingsPage(
                            guide: guide,
                            initialTab: n.type == 'booking_paid' ? 1 : 0,
                          ),
                        ),
                      );
                    }
                  } else if (n.type == 'provider_reservation_created' || n.type == 'provider_reservation_paid') {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProviderReservationsPage(showAppBar: true)),
                    );
                  } else if (n.type.contains('booking')) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MyGuideBookingsPage()),
                    );
                  } else if (n.type.contains('reservation')) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MyReservationsPage()),
                    );
                  } else if (n.type == 'payment_success' || n.type == 'payment_declined') {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TouristPaymentsPage()),
                    );
                  }
                },
                child: Container(
                  color: n.isRead ? Colors.transparent : Colors.teal.withValues(alpha: 0.05),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: bgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: iconColor, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    n.title,
                                    style: TextStyle(
                                      fontWeight: n.isRead ? FontWeight.w600 : FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Text(
                                  n.timeAgo,
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              n.message,
                              style: TextStyle(
                                fontSize: 13,
                                color: n.isRead ? Colors.grey.shade700 : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!n.isRead) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(top: 6),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade700,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
