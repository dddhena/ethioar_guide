import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../models/service_provider.dart';
import '../../models/provider_service.dart';
import '../../models/reservation.dart';
import '../../models/payment.dart';
import '../../services/auth_service.dart';
import '../../services/chapa_service.dart';
import '../../services/payment_service.dart';
import '../../services/service_provider_service.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/qr_ticket_modal.dart';
import '../../widgets/snackbar_helper.dart';
import '../payment/chapa_checkout_page.dart';
import '../providers/my_reservations_page.dart';

class BookingPaymentFlowPage extends StatefulWidget {
  final ServiceProvider provider;
  final ProviderService serviceItem;

  /// Extra services the tourist selected alongside [serviceItem].
  /// All items are summed into a single reservation & payment.
  final List<ProviderService>? additionalServiceItems;
  final Reservation? existingReservation;

  const BookingPaymentFlowPage({
    super.key,
    required this.provider,
    required this.serviceItem,
    this.additionalServiceItems,
    this.existingReservation,
  });

  @override
  State<BookingPaymentFlowPage> createState() => _BookingPaymentFlowPageState();
}

class _BookingPaymentFlowPageState extends State<BookingPaymentFlowPage> {
  final ServiceProviderService _service = ServiceProviderService();
  final AuthService _auth = AuthService();

  int _currentStep = 0; // 0: Details, 1: Review, 2: Payment Method, 3: Processing, 4: Result

  // Step 1 Form Data
  late DateTime _checkInDate;
  DateTime? _checkOutDate;
  int _guests = 1;
  final TextEditingController _touristNameCtrl = TextEditingController();
  final TextEditingController _touristEmailCtrl = TextEditingController();
  final TextEditingController _touristPhoneCtrl = TextEditingController();
  final TextEditingController _specialRequestsCtrl = TextEditingController();

  // Step 3 Payment Data
  String _selectedMethod = 'chapa'; // 'chapa', 'cbe_birr', 'card'
  final TextEditingController _paymentPhoneCtrl = TextEditingController();

  // Step 4 & 5 Processing / Result
  String _processingStatusText = 'Initiating transaction...';
  bool _submittingRequest = false;
  bool _isRequestSubmitted = false;
  bool _paymentSuccess = false;
  String _transactionId = '';
  String _createdReservationId = '';
  String _createdPaymentId = '';
  String _createdQrToken = '';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingReservation;
    if (existing != null) {
      _currentStep = 2; // Jump directly to Payment Method for accepted bookings
      _checkInDate = existing.checkInDate;
      _checkOutDate = existing.checkOutDate;
      _guests = existing.numberOfGuests;
      _touristNameCtrl.text = existing.touristName;
      _touristEmailCtrl.text = existing.touristEmail;
      _touristPhoneCtrl.text = existing.touristPhone;
      _specialRequestsCtrl.text = existing.specialRequests;
      _createdReservationId = existing.id;
    } else {
      _checkInDate = DateTime.now().add(const Duration(days: 1));
      if (widget.provider.businessType == 'hotel') {
        _checkOutDate = _checkInDate.add(const Duration(days: 1));
      }

      final user = _auth.currentUser;
      if (user != null) {
        _touristNameCtrl.text = user.displayName ?? '';
        _touristEmailCtrl.text = user.email ?? '';
      }
    }
    _paymentPhoneCtrl.text = _touristPhoneCtrl.text.trim();
  }

  @override
  void dispose() {
    _touristNameCtrl.dispose();
    _touristEmailCtrl.dispose();
    _touristPhoneCtrl.dispose();
    _specialRequestsCtrl.dispose();
    _paymentPhoneCtrl.dispose();
    super.dispose();
  }

  /// All services included in this booking (primary + extras).
  List<ProviderService> get _allServiceItems => [
        widget.serviceItem,
        ...?widget.additionalServiceItems,
      ];

  String get _serviceLabel =>
      _allServiceItems.map((s) => s.name).join(' + ');

  String get _serviceIdsCsv =>
      _allServiceItems.map((s) => s.id).where((id) => id.isNotEmpty).join(',');

  double get _baseUnitPrice =>
      _allServiceItems.fold(0.0, (sum, s) => sum + s.price);

  int get _nights {
    if (_checkOutDate == null) return 1;
    final diff = _checkOutDate!.difference(_checkInDate).inDays;
    return diff <= 0 ? 1 : diff;
  }

  double get _calculatedTotal {
    if (widget.existingReservation != null) {
      return widget.existingReservation!.totalAmount;
    }
    final basePrice = _baseUnitPrice;
    if (widget.provider.businessType == 'hotel') {
      return basePrice * _nights;
    }
    return basePrice * _guests;
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  Future<void> _submitReservationRequest() async {
    final user = _auth.currentUser;
    if (user == null) {
      SnackbarHelper.show(context, 'Please log in to submit a reservation request.');
      return;
    }

    setState(() => _submittingRequest = true);
    try {
      for (final item in _allServiceItems) {
        final availErr = await _service.checkServiceAvailability(
          serviceItem: item,
          touristId: user.uid,
          checkInDate: _checkInDate,
          checkOutDate: _checkOutDate,
          numberOfGuests: _guests,
        );
        if (!mounted) return;
        if (availErr != null) {
          setState(() => _submittingRequest = false);
          SnackbarHelper.show(context, availErr);
          return;
        }
      }

      final reservation = Reservation(
        id: '',
        touristId: user.uid,
        touristName: _touristNameCtrl.text.trim(),
        touristEmail: _touristEmailCtrl.text.trim(),
        touristPhone: _touristPhoneCtrl.text.trim(),
        providerId: widget.provider.id,
        providerName: widget.provider.businessName,
        serviceId: _serviceIdsCsv,
        serviceName: _serviceLabel,
        serviceType: widget.provider.businessType,
        checkInDate: _checkInDate,
        checkOutDate: _checkOutDate,
        numberOfGuests: _guests,
        totalAmount: _calculatedTotal,
        specialRequests: _specialRequestsCtrl.text.trim(),
        status: 'pending',
        paymentStatus: 'unpaid',
      );

      final resId = await _service.createReservation(reservation);
      if (!mounted) return;
      setState(() {
        _submittingRequest = false;
        _isRequestSubmitted = true;
        _createdReservationId = resId;
        _currentStep = 4;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submittingRequest = false);
      SnackbarHelper.show(context, 'Could not submit reservation request: $e');
    }
  }

  // ==========================================
  // PAYMENT PROCESSING & GATEWAY SIMULATION
  // ==========================================

  Future<void> _processPayment() async {
    final phone = _paymentPhoneCtrl.text.trim();
    if (phone.isEmpty && _selectedMethod == 'cbe_birr') {
      SnackbarHelper.show(context, 'Please enter your phone number for CBE Birr.');
      return;
    }

    setState(() {
      _currentStep = 3;
      _processingStatusText = _selectedMethod == 'chapa'
          ? 'Connecting to Chapa ${ApiConfig.isChapaSandbox ? "Test" : "Live"} Gateway...'
          : 'Connecting to Payment Gateway...';
      _errorMessage = null;
    });

    try {
      if (_selectedMethod == 'chapa' && ApiConfig.hasChapaKeys) {
        // ── Real Chapa hosted checkout ──────────────────────────────
        final txRef = ChapaService.generateTxRef('BOOKING');
        final init = await PaymentService().initiateChapaPayment(
          amount: _calculatedTotal,
          email: _touristEmailCtrl.text.trim().isNotEmpty
              ? _touristEmailCtrl.text.trim()
              : 'guest@ethioar.guide',
          firstName: _touristNameCtrl.text.trim().isNotEmpty
              ? _touristNameCtrl.text.trim().split(' ').first
              : 'Guest',
          lastName: _touristNameCtrl.text.trim().split(' ').length > 1
              ? _touristNameCtrl.text.trim().split(' ').sublist(1).join(' ')
              : null,
          phone: phone.isNotEmpty ? phone : null,
          txRef: txRef,
          title: 'Booking: $_serviceLabel',
          description:
              'Payment for $_serviceLabel at ${widget.provider.businessName}',
        );

        if (!mounted) return;
        if (!init.success || init.checkoutUrl == null) {
          setState(() {
            _paymentSuccess = false;
            _currentStep = 4;
            _errorMessage = init.message;
          });
          return;
        }

        setState(() {
          _processingStatusText = 'Complete payment in Chapa secure checkout...';
        });

        final paid = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ChapaCheckoutPage(checkoutUrl: init.checkoutUrl!),
          ),
        );
        if (!mounted) return;

        if (paid != true) {
          setState(() {
            _paymentSuccess = false;
            _currentStep = 4;
            _errorMessage = 'Payment was cancelled before completion.';
          });
          return;
        }

        setState(() {
          _processingStatusText = 'Verifying transaction with Chapa...';
        });

        final verify = await PaymentService().verifyChapaTransaction(txRef);
        if (!mounted) return;
        if (!verify.success) {
          setState(() {
            _paymentSuccess = false;
            _currentStep = 4;
            _errorMessage =
                'Chapa payment was not completed (${verify.status}). ${verify.message}';
          });
          return;
        }

        _transactionId = txRef;
      } else {
        // Simulated/manual gateways (CBE Birr, Card)
        await Future.delayed(const Duration(seconds: 2));
        _transactionId = PaymentService.generateTransactionReference(_selectedMethod);
      }

      if (!mounted) return;
      setState(() {
        _processingStatusText = 'Verifying transaction with gateway...';
      });

      await Future.delayed(const Duration(milliseconds: 900));

      final existing = widget.existingReservation;
      if (existing != null) {
        _createdQrToken = await _service.completeReservationPayment(
          reservation: existing,
          paymentMethod: _selectedMethod,
          transactionId: _transactionId,
        );
        _createdReservationId = existing.id;
      } else {
        final user = _auth.currentUser;
        final touristUid = user?.uid ?? 'tourist-${DateTime.now().millisecondsSinceEpoch}';

        final reservation = Reservation(
          id: '',
          touristId: touristUid,
          touristName: _touristNameCtrl.text.trim(),
          touristEmail: _touristEmailCtrl.text.trim(),
          touristPhone: _touristPhoneCtrl.text.trim(),
          providerId: widget.provider.id,
          providerName: widget.provider.businessName,
          serviceId: _serviceIdsCsv,
          serviceName: _serviceLabel,
          serviceType: widget.provider.businessType,
          checkInDate: _checkInDate,
          checkOutDate: _checkOutDate,
          numberOfGuests: _guests,
          totalAmount: _calculatedTotal,
          specialRequests: _specialRequestsCtrl.text.trim(),
          status: 'pending',
          paymentStatus: 'paid',
          paymentMethod: _selectedMethod,
          paymentTransactionId: _transactionId,
        );

        _createdReservationId = await _service.createReservation(reservation);
        _createdQrToken = 'ETHIOAR-RES-$_createdReservationId';

        final payment = Payment(
          id: '',
          userId: touristUid,
          bookingId: _createdReservationId,
          providerId: widget.provider.id,
          amount: _calculatedTotal,
          paymentMethod: _selectedMethod,
          transactionId: _transactionId,
          status: 'completed',
          receiptUrl: 'https://receipts.ethioar.guide/tx/$_transactionId',
          createdAt: DateTime.now(),
        );

        _createdPaymentId = await _service.createPayment(payment);
      }

      if (!mounted) return;
      setState(() {
        _paymentSuccess = true;
        _currentStep = 4;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _paymentSuccess = false;
        _currentStep = 4;
        _errorMessage = 'Gateway error: $e';
      });
    }
  }

  // ==========================================
  // WIDGET STEP BUILDERS
  // ==========================================

  Widget _buildStep1Details() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Service header card
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      widget.provider.businessType == 'hotel'
                          ? Icons.hotel
                          : widget.provider.businessType == 'restaurant'
                              ? Icons.restaurant
                              : Icons.directions_car,
                      color: Colors.teal.shade800,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _serviceLabel,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.provider.businessName,
                          style: TextStyle(color: Colors.teal.shade800, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_allServiceItems.length} option${_allServiceItems.length == 1 ? '' : 's'} • ${_baseUnitPrice.toStringAsFixed(0)} ETB base',
                          style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Tourist Contact Form
          const Text('1. Tourist Information', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          TextFormField(
            controller: _touristNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Full Name *',
              prefixIcon: Icon(Icons.person),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _touristPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _touristEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Booking schedule
          const Text('2. Schedule & Guests', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text('Check-In: ${_formatDate(_checkInDate)}'),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _checkInDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setState(() {
                        _checkInDate = picked;
                        if (_checkOutDate != null && _checkOutDate!.isBefore(picked)) {
                          _checkOutDate = picked.add(const Duration(days: 1));
                        }
                      });
                    }
                  },
                ),
              ),
              if (widget.provider.businessType == 'hotel') ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event, size: 16),
                    label: Text('Check-Out: ${_checkOutDate != null ? _formatDate(_checkOutDate!) : 'Pick'}'),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _checkOutDate ?? _checkInDate.add(const Duration(days: 1)),
                        firstDate: _checkInDate.add(const Duration(days: 1)),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => _checkOutDate = picked);
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Guest Counter
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.provider.businessType == 'hotel' ? 'Number of Guests:' : 'Quantity / Guests:',
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: _guests > 1 ? () => setState(() => _guests--) : null,
                  ),
                  Text('$_guests', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => setState(() => _guests++),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),

          TextFormField(
            controller: _specialRequestsCtrl,
            decoration: const InputDecoration(
              labelText: 'Special Requests / Notes (Optional)',
              prefixIcon: Icon(Icons.notes),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              if (_touristNameCtrl.text.trim().isEmpty) {
                SnackbarHelper.show(context, 'Please enter your name.');
                return;
              }
              setState(() => _currentStep = 1);
            },
            child: const Text('Review Booking Summary →', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Review() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Order summary card
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.receipt_long, color: Colors.teal.shade800),
                      const SizedBox(width: 8),
                      const Text('Booking Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Divider(height: 24),
                  _summaryRow('Service', _serviceLabel),
                  _summaryRow('Provider', widget.provider.businessName),
                  _summaryRow('Tourist Name', _touristNameCtrl.text.trim()),
                  _summaryRow('Dates', widget.provider.businessType == 'hotel'
                      ? '${_formatDate(_checkInDate)} - ${_formatDate(_checkOutDate!)} ($_nights night${_nights == 1 ? '' : 's'})'
                      : _formatDate(_checkInDate)),
                  _summaryRow('Guests', '$_guests guest${_guests == 1 ? '' : 's'}'),
                  if (_specialRequestsCtrl.text.trim().isNotEmpty)
                    _summaryRow('Special Note', _specialRequestsCtrl.text.trim()),
                  const Divider(height: 24),
                  _summaryRow('Base Price', '${_baseUnitPrice.toStringAsFixed(2)} ETB'),
                  _summaryRow('Service Fee (5%)', '${(_calculatedTotal * 0.05).toStringAsFixed(2)} ETB'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total to Pay:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal)),
                        Text(
                          '${_calculatedTotal.toStringAsFixed(2)} ETB',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.teal.shade900),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _currentStep = 0),
                  child: const Text('← Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: _submittingRequest
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  onPressed: _submittingRequest ? null : _submitReservationRequest,
                  label: Text(
                    _submittingRequest ? 'Submitting Request...' : 'Send Reservation Request',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3PaymentMethod() {
    final isChapaSandbox = ApiConfig.isChapaSandbox;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Select Payment Gateway', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 4),
          Text('Secure checkout powered by Chapa — cards, Telebirr, CBE Birr & bank transfers:', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          const SizedBox(height: 14),

          // 1. Chapa (primary gateway)
          _paymentMethodTile(
            id: 'chapa',
            title: 'Chapa',
            subtitle: 'Cards, Telebirr, CBE Birr & Bank Transfer — secure checkout',
            icon: Icons.bolt,
            iconColor: Colors.teal.shade700,
            bgColor: Colors.teal.shade50,
            badge: isChapaSandbox ? '🧪 Test Mode' : '🟢 Live',
          ),

          // 2. CBE Birr
          _paymentMethodTile(
            id: 'cbe_birr',
            title: 'CBE Birr',
            subtitle: 'Commercial Bank of Ethiopia',
            icon: Icons.account_balance,
            iconColor: Colors.purple.shade700,
            bgColor: Colors.purple.shade50,
          ),

          // 3. Card
          _paymentMethodTile(
            id: 'card',
            title: 'Debit / Credit Card',
            subtitle: 'Visa, Mastercard & Local Bank Cards',
            icon: Icons.credit_card,
            iconColor: Colors.orange.shade700,
            bgColor: Colors.orange.shade50,
          ),

          const SizedBox(height: 16),

          // Phone input (only needed for CBE Birr)
          if (_selectedMethod == 'cbe_birr') ...[
            const Text(
              'CBE Birr Mobile Number:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _paymentPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.phone_android),
                hintText: '09XXXXXXXX',
                border: OutlineInputBorder(),
                helperText: 'You will receive a payment prompt on this number',
              ),
            ),
            const SizedBox(height: 20),
          ],

          Row(
            children: [
              if (widget.existingReservation == null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _currentStep = 1),
                    child: const Text('← Review'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.lock),
                  label: Text(
                    'Pay ${_calculatedTotal.toStringAsFixed(0)} ETB Now',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  onPressed: _processPayment,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentMethodTile({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    String? badge,
  }) {
    final isSelected = _selectedMethod == id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isSelected ? bgColor.withValues(alpha: 0.5) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? iconColor : Colors.grey.shade300,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: () => setState(() => _selectedMethod = id),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor),
        ),
        title: Row(
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green.shade800),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        trailing: Radio<String>(
          value: id,
          groupValue: _selectedMethod,
          activeColor: iconColor,
          onChanged: (val) {
            if (val != null) setState(() => _selectedMethod = val);
          },
        ),
      ),
    );
  }

  Widget _buildStep4Processing() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(strokeWidth: 4),
            const SizedBox(height: 24),
            Text(
              'Processing Payment...',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal.shade900),
            ),
            const SizedBox(height: 12),
            Text(
              _processingStatusText,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.amber.shade900),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Please keep this window open while the transaction is being verified.',
                      style: TextStyle(color: Colors.amber.shade900, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildStep5Result() {
    if (_isRequestSubmitted) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.teal.shade200),
              ),
              child: Column(
                children: [
                  Icon(Icons.mark_email_read_outlined, size: 64, color: Colors.teal.shade700),
                  const SizedBox(height: 12),
                  const Text(
                    'Reservation Request Sent!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your request for $_serviceLabel at ${widget.provider.businessName} is waiting for provider acceptance. Once accepted, you can pay in My Reservations to unlock your single-use QR Pass.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.teal.shade900),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Request Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const Divider(height: 20),
                    _summaryRow('Request ID', _createdReservationId),
                    _summaryRow('Service', _serviceLabel),
                    _summaryRow('Dates', widget.provider.businessType == 'hotel' && _checkOutDate != null
                        ? '${_formatDate(_checkInDate)} - ${_formatDate(_checkOutDate!)}'
                        : _formatDate(_checkInDate)),
                    _summaryRow('Estimated Total', '${_calculatedTotal.toStringAsFixed(0)} ETB'),
                    _summaryRow('Status', 'Pending Provider Acceptance'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.bookmark_border),
              label: const Text('View in My Reservations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const MyReservationsPage()),
                );
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done & Return to Provider'),
            ),
          ],
        ),
      );
    }

    if (!_paymentSuccess) {
      // FAILED STATE
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.error_outline, size: 64, color: Colors.red.shade700),
              ),
              const SizedBox(height: 18),
              const Text('Payment Failed', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.red)),
              const SizedBox(height: 10),
              Text(
                _errorMessage ?? 'Your transaction could not be completed. Please try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
              ),
              const SizedBox(height: 16),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                onPressed: () => setState(() => _currentStep = 2),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel and Return'),
              ),
            ],
          ),
        ),
      );
    }

    // SUCCESS STATE
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Column(
              children: [
                Icon(Icons.check_circle, size: 64, color: Colors.green.shade700),
                const SizedBox(height: 12),
                const Text(
                  'Payment & Booking Successful!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your reservation request has been submitted to ${widget.provider.businessName}.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.green.shade900),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Receipt details card
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Payment Receipt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const Divider(height: 20),
                  _summaryRow('Transaction ID', _transactionId),
                  if (_createdPaymentId.isNotEmpty) _summaryRow('Payment ID', _createdPaymentId),
                  _summaryRow('Method', _selectedMethod == 'chapa' ? 'Chapa' : _selectedMethod.toUpperCase()),
                  _summaryRow('Amount Paid', '${_calculatedTotal.toStringAsFixed(2)} ETB'),
                  _summaryRow('Status', 'PAID / CONFIRMED'),
                  _summaryRow('QR Entry Pass', 'Active (Single-Use)'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.qr_code_rounded),
            label: const Text('View QR Entry Pass', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            onPressed: () {
              final token = _createdQrToken.isNotEmpty
                  ? _createdQrToken
                  : 'ETHIOAR-RES-$_createdReservationId';
              QrTicketModal.show(
                context: context,
                ticketId: token,
                title: _serviceLabel,
                providerName: widget.provider.businessName,
                touristName: _touristNameCtrl.text.trim(),
                dateLabel: widget.provider.businessType == 'hotel' && _checkOutDate != null
                    ? '${_formatDate(_checkInDate)} - ${_formatDate(_checkOutDate!)}'
                    : _formatDate(_checkInDate),
                guestsLabel: '$_guests People',
                isUsed: false,
                headerLabel: 'RESERVATION ENTRY PASS',
                providerLabel: 'Provider',
                amountLabel: '${_calculatedTotal.toStringAsFixed(0)} ETB',
              );
            },
          ),
          const SizedBox(height: 10),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.bookmark_border),
            label: const Text('View in My Reservations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const MyReservationsPage()),
              );
            },
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String stepTitle;
    switch (_currentStep) {
      case 0:
        stepTitle = '1. Booking Details';
        break;
      case 1:
        stepTitle = '2. Review Booking';
        break;
      case 2:
        stepTitle = '3. Choose Payment';
        break;
      case 3:
        stepTitle = 'Processing Payment';
        break;
      case 4:
        stepTitle = _isRequestSubmitted
            ? 'Request Submitted'
            : _paymentSuccess
                ? 'Booking Confirmed'
                : 'Payment Failed';
        break;
      default:
        stepTitle = 'Book Service';
    }

    return AppScaffold(
      title: stepTitle,
      body: _currentStep == 0
          ? _buildStep1Details()
          : _currentStep == 1
              ? _buildStep2Review()
              : _currentStep == 2
                  ? _buildStep3PaymentMethod()
                  : _currentStep == 3
                      ? _buildStep4Processing()
                      : _buildStep5Result(),
    );
  }
}
