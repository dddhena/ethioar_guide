import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../models/booking.dart';
import '../../services/daraja_service.dart';
import '../../services/guide_service.dart';
import '../../services/payment_service.dart';
import '../../theme/ethio_theme.dart';
import '../qr_ticket_modal.dart';
import '../snackbar_helper.dart';

/// Shared payment modal for accepted tour bookings.
/// Pays via Safaricom Ethiopia M-Pesa, Telebirr, CBE Birr, or Card,
/// generates the single-use QR Tour Pass, and displays it immediately.
class TourBookingPaymentDialog {
  static void showQrTicket(BuildContext context, Booking b) {
    QrTicketModal.show(
      context: context,
      ticketId: b.effectiveQrToken,
      title: b.tourName.isEmpty ? 'Guided Tour' : b.tourName,
      providerName: b.guideName.isEmpty ? 'Tour Guide' : b.guideName,
      touristName: b.touristName.isEmpty ? 'Tourist' : b.touristName,
      dateLabel: b.formattedTourDate,
      guestsLabel: '${b.numberOfParticipants} Participants',
      isUsed: b.qrUsed || b.isCompleted,
      headerLabel: 'GUIDED TOUR QR PASS',
      providerLabel: 'Tour Guide',
      amountLabel: b.formattedTotal,
    );
  }

  static Future<bool> payAndShowQr(BuildContext context, Booking b) async {
    final guideService = GuideService();
    final paymentService = PaymentService();
    String selectedMethod = 'daraja_mpesa';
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
              title: const Text(
                'Pay for Accepted Tour',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
                            b.tourName.isEmpty ? 'Guided Tour' : b.tourName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Guide: ${b.guideName} • ${b.formattedTourDate}',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Total Due: ${b.formattedTotal}',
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
                    const Text(
                      'Select Payment Method',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('🟢 Safaricom M-Pesa'),
                          selected: selectedMethod == 'daraja_mpesa',
                          onSelected: processing ? null : (_) => setDialog(() => selectedMethod = 'daraja_mpesa'),
                        ),
                        ChoiceChip(
                          label: const Text('📱 Telebirr'),
                          selected: selectedMethod == 'telebirr',
                          onSelected: processing ? null : (_) => setDialog(() => selectedMethod = 'telebirr'),
                        ),
                        ChoiceChip(
                          label: const Text('🏦 CBE Birr'),
                          selected: selectedMethod == 'cbe_birr',
                          onSelected: processing ? null : (_) => setDialog(() => selectedMethod = 'cbe_birr'),
                        ),
                        ChoiceChip(
                          label: const Text('💳 Card'),
                          selected: selectedMethod == 'card',
                          onSelected: processing ? null : (_) => setDialog(() => selectedMethod = 'card'),
                        ),
                      ],
                    ),
                    if (selectedMethod == 'daraja_mpesa' || selectedMethod == 'telebirr') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: phoneCtrl,
                        enabled: !processing,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: selectedMethod == 'daraja_mpesa'
                              ? 'Safaricom Ethiopia Phone (07XXXXXXXX)'
                              : 'Telebirr Mobile Number',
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
                      const Row(
                        children: [
                          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Processing payment & generating QR Pass...',
                              style: TextStyle(fontSize: 12),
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
                  child: const Text('Cancel'),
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
                          if (selectedMethod == 'daraja_mpesa' && !DarajaService.isValidEthiopianPhone(phone)) {
                            setDialog(() => errorMsg = 'Enter a valid Ethiopian phone (e.g. 0770000000).');
                            return;
                          }
                          if (selectedMethod == 'telebirr' && phone.isEmpty) {
                            setDialog(() => errorMsg = 'Enter your Telebirr mobile number.');
                            return;
                          }

                          setDialog(() {
                            processing = true;
                            errorMsg = null;
                          });

                          try {
                            String txId = PaymentService.generateTransactionReference(selectedMethod);

                            if (selectedMethod == 'daraja_mpesa') {
                              final res = await paymentService.initiateDarajaStkPush(
                                phone: phone,
                                amount: b.totalAmount > 0 ? b.totalAmount : 1,
                                accountReference: b.id,
                                description: 'Tour Payment: ${b.tourName}',
                              );
                              if (!res.success) {
                                setDialog(() {
                                  processing = false;
                                  errorMsg = res.errorMessage ?? res.responseDescription;
                                });
                                return;
                              }
                              if (!res.isSandboxSimulation && res.checkoutRequestId.isNotEmpty) {
                                txId = res.checkoutRequestId;
                              }
                              if (ctx.mounted && ApiConfig.isDarajaSandbox && res.isSandboxSimulation) {
                                await Future.delayed(const Duration(milliseconds: 600));
                              }
                            } else if (selectedMethod == 'telebirr') {
                              final res = await paymentService.initiateTelebirrPayment(
                                phone: phone,
                                amount: b.totalAmount > 0 ? b.totalAmount : 1,
                                orderId: b.id,
                                title: b.tourName,
                              );
                              if (res.transactionId.isNotEmpty) txId = res.transactionId;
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
                              errorMsg = 'Payment failed: $e';
                            });
                          }
                        },
                  child: Text('Pay ${b.formattedTotal}'),
                ),
              ],
            );
          },
        );
      },
    );

    if (paidSuccess == true && context.mounted) {
      SnackbarHelper.show(context, 'Payment successful! Your single-use QR Tour Pass is ready.');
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
