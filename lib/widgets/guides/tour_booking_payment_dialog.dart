import 'package:flutter/material.dart';
import '../../l10n/l10n_context.dart';
import '../../config/api_config.dart';
import '../../models/booking.dart';
import '../../services/chapa_service.dart';
import '../../services/guide_service.dart';
import '../../services/payment_service.dart';
import '../../theme/ethio_theme.dart';
import '../qr_ticket_modal.dart';
import '../snackbar_helper.dart';
import '../../pages/payment/chapa_checkout_page.dart';

/// Shared payment modal for accepted tour bookings.
/// Pays via Chapa (cards, Telebirr, CBE Birr, bank transfer), CBE Birr, or Card,
/// generates the single-use QR Tour Pass, and displays it immediately.
class TourBookingPaymentDialog {
  static void showQrTicket(BuildContext context, Booking b) {
    QrTicketModal.show(
      context: context,
      ticketId: b.effectiveQrToken,
      title: b.tourName.isEmpty ? context.l10n.tgGuidedTourFallback : b.tourName,
      providerName: b.guideName.isEmpty ? context.l10n.tgTourGuideFallback : b.guideName,
      touristName: b.touristName.isEmpty ? context.l10n.roleTourist : b.touristName,
      dateLabel: b.formattedTourDate,
      guestsLabel: context.l10n.tgParticipantsCount(b.numberOfParticipants),
      isUsed: b.qrUsed || b.isCompleted,
      headerLabel: context.l10n.tgQrPassHeader,
      providerLabel: context.l10n.tgTourGuideFallback,
      amountLabel: b.formattedTotal,
    );
  }

  static Future<bool> payAndShowQr(BuildContext context, Booking b) async {
    final guideService = GuideService();
    final paymentService = PaymentService();
    String selectedMethod = 'chapa';
    final l10n = context.l10n;
    final phoneCtrl = TextEditingController(
      text: b.touristPhone.isNotEmpty ? b.touristPhone : '0770000000',
    );
    bool processing = false;
    String? errorMsg;

    final paidSuccess = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Text(
                l10n.bookingPayTitle,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: EthioColors.cream,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.tourName.isEmpty ? l10n.tgGuidedTourFallback : b.tourName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.bookingGuideLine(b.guideName, b.formattedTourDate),
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.tgTotalDueAmount(b.formattedTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: EthioColors.forest,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.bookingSelectMethod,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('⚡ Chapa'),
                          selected: selectedMethod == 'chapa',
                          onSelected: processing ? null : (_) => setDialog(() => selectedMethod = 'chapa'),
                        ),
                        ChoiceChip(
                          label: const Text('🏦 CBE Birr'),
                          selected: selectedMethod == 'cbe_birr',
                          onSelected: processing ? null : (_) => setDialog(() => selectedMethod = 'cbe_birr'),
                        ),
                        ChoiceChip(
                          label: Text(l10n.tgCardMethod),
                          selected: selectedMethod == 'card',
                          onSelected: processing ? null : (_) => setDialog(() => selectedMethod = 'card'),
                        ),
                      ],
                    ),
                    if (selectedMethod == 'cbe_birr') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: phoneCtrl,
                        enabled: !processing,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: l10n.tgCbeNumber,
                          prefixIcon: const Icon(Icons.phone),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                    ],
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                    if (processing) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.bookingProcessing,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: processing ? null : () => Navigator.of(ctx).pop(false),
                  child: Text(l10n.commonCancel),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EthioColors.forest,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: processing
                      ? null
                      : () async {
                          final phone = phoneCtrl.text.trim();
                          if (selectedMethod == 'cbe_birr' && phone.isEmpty) {
                            setDialog(() => errorMsg = l10n.tgEnterCbeNumber);
                            return;
                          }

                          setDialog(() {
                            processing = true;
                            errorMsg = null;
                          });

                          try {
                            String txId = PaymentService.generateTransactionReference(selectedMethod);

                            if (selectedMethod == 'chapa' && ApiConfig.hasChapaKeys) {
                              // Real Chapa hosted checkout
                              final txRef = ChapaService.generateTxRef('TOUR');
                              final init = await paymentService.initiateChapaPayment(
                                amount: b.totalAmount > 0 ? b.totalAmount : 1,
                                email: b.touristEmail.isNotEmpty
                                    ? b.touristEmail
                                    : 'guest@ethioar.guide',
                                firstName: b.touristName.trim().split(' ').first.isNotEmpty
                                    ? b.touristName.trim().split(' ').first
                                    : l10n.bkGuest,
                                phone: phone.isNotEmpty ? phone : null,
                                txRef: txRef,
                                title: l10n.tgTourPaymentTitle(b.tourName),
                              );
                              if (!init.success || init.checkoutUrl == null) {
                                setDialog(() {
                                  processing = false;
                                  errorMsg = init.message;
                                });
                                return;
                              }
                              if (ctx.mounted) {
                                final paid = await Navigator.of(ctx).push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) => ChapaCheckoutPage(checkoutUrl: init.checkoutUrl!),
                                  ),
                                );
                                if (paid != true) {
                                  setDialog(() {
                                    processing = false;
                                    errorMsg = l10n.bookingPaymentCancelled;
                                  });
                                  return;
                                }
                                final verify = await paymentService.verifyChapaTransaction(txRef);
                                if (!verify.success) {
                                  setDialog(() {
                                    processing = false;
                                    errorMsg =
                                        l10n.tgChapaIncomplete(verify.status);
                                  });
                                  return;
                                }
                              }
                              txId = txRef;
                            } else {
                              await Future.delayed(const Duration(milliseconds: 700));
                            }

                            await guideService.completeBookingPayment(
                              booking: b,
                              paymentMethod: selectedMethod,
                              transactionId: txId,
                            );

                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } catch (e) {
                            setDialog(() {
                              processing = false;
                              errorMsg = l10n.tgPaymentFailed('$e');
                            });
                          }
                        },
                  child: Text(l10n.tgPayAmount(b.formattedTotal)),
                ),
              ],
            );
          },
        );
      },
    );

    if (paidSuccess == true && context.mounted) {
      SnackbarHelper.show(context, context.l10n.tgPaymentSuccess);
      final updated = b.copyWith(
        status: 'confirmed',
        paymentStatus: 'paid',
        qrCodeToken: b.effectiveQrToken,
        qrUsed: false,
      );
      showQrTicket(context, updated);
      return true;
    }
    return false;
  }
}
