import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../services/cart_service.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/map_picker_sheet.dart';

class CheckoutScreen extends StatefulWidget {
  final Map<String, dynamic>? checkoutData;

  const CheckoutScreen({
    super.key,
    this.checkoutData,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final BookingService _bookingService = BookingService();

  late String _title;
  late String _type; // 'event' or 'service'
  late String _itemId;
  late double _unitPrice;
  String? _image;
  String? _ticketType;
  int _quantity = 1;

  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _locationController = TextEditingController();
  final _fullAddressController = TextEditingController();
  final _alternatePhoneController = TextEditingController();
  final _promoController = TextEditingController();
  final _upiController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _cardExpiryController = TextEditingController();
  final _cardCvvController = TextEditingController();

  String _paymentMethod = 'card'; // 'card', 'upi', 'wallet'
  bool _isLoading = false;
  bool _promoApplied = false;
  String? _errorMessage;

  double get _totalPrice => _unitPrice * _quantity;

  @override
  void initState() {
    super.initState();
    final data = widget.checkoutData ?? {};
    _title = data['title']?.toString() ?? 'Booking';
    _type = data['type']?.toString() ?? 'event';
    _itemId = data['id']?.toString() ?? '';
    _image = data['image']?.toString();
    _ticketType = data['ticketType']?.toString();
    _quantity = (data['quantity'] is num) ? (data['quantity'] as num).toInt() : 1;
    if (_quantity < 1) _quantity = 1;

    final rawPrice =
        (data['price'] is num) ? (data['price'] as num).toDouble() : 0.0;
    final rawUnit =
        (data['unitPrice'] is num) ? (data['unitPrice'] as num).toDouble() : null;
    _unitPrice = rawUnit ?? (rawPrice / _quantity);

    final initialDate = data['date']?.toString() ?? '';
    _dateController.text = initialDate.isNotEmpty
        ? initialDate
        : DateTime.now().add(const Duration(days: 3)).toString().substring(0, 10);

    final initialTime = data['time']?.toString() ?? '';
    _timeController.text = initialTime.isNotEmpty ? initialTime : '10:00 AM';

    _locationController.text = data['location']?.toString() ?? '';
  }

  @override
  void dispose() {
    _dateController.dispose();
    _timeController.dispose();
    _locationController.dispose();
    _fullAddressController.dispose();
    _alternatePhoneController.dispose();
    _promoController.dispose();
    _upiController.dispose();
    _cardNumberController.dispose();
    _cardExpiryController.dispose();
    _cardCvvController.dispose();
    super.dispose();
  }

  String _formatCurrency(double price) {
    final numStr = price.toStringAsFixed(0);
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return '₹${numStr.replaceAllMapped(reg, (m) => '${m[1]},')}';
  }

  String _formattedDateLabel() {
    final raw = _dateController.text.trim();
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw.isNotEmpty ? raw : 'Select Date';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    DateTime initial = now.add(const Duration(days: 3));
    try {
      final parsed = DateTime.tryParse(_dateController.text.trim());
      if (parsed != null && !parsed.isBefore(now)) {
        initial = parsed;
      }
    } catch (_) {}

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)),
    );

    if (picked != null && mounted) {
      final y = picked.year.toString();
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      setState(() {
        _dateController.text = '$y-$m-$d';
      });
    }
  }

  Future<void> _pickLocationOnMap() async {
    final result = await MapPickerSheet.show(context);
    if (result != null && mounted) {
      setState(() {
        _locationController.text = result.address;
        if (_fullAddressController.text.trim().isEmpty) {
          _fullAddressController.text = result.address;
        }
      });
    }
  }

  Widget _buildLocationAndContactFields() {
    return Column(
      children: [
        TextFormField(
          controller: _locationController,
          onChanged: (_) => setState(() {}),
          style: GoogleFonts.poppins(fontSize: 13),
          decoration: _fieldDecoration(
            hint: 'Tap to select location on map',
            icon: Icons.location_on_outlined,
          ).copyWith(
            suffixIcon: IconButton(
              onPressed: _pickLocationOnMap,
              tooltip: 'Select on Map',
              icon: const Icon(
                Icons.map_rounded,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          onTap: _pickLocationOnMap,
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Please select or enter venue/address';
            }
            return null;
          },
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _fullAddressController,
          maxLines: 2,
          style: GoogleFonts.poppins(fontSize: 13),
          decoration: _fieldDecoration(
            hint: 'Full Address (House/Flat, Street, Landmark, Pincode)',
            icon: Icons.home_outlined,
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _alternatePhoneController,
          keyboardType: TextInputType.phone,
          style: GoogleFonts.poppins(fontSize: 13),
          decoration: _fieldDecoration(
            hint: 'Alternate Phone Number (Optional)',
            icon: Icons.phone_outlined,
          ),
        ),
      ],
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );

    if (picked != null && mounted) {
      final hour12 = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
      final minute = picked.minute.toString().padLeft(2, '0');
      final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
      setState(() {
        _timeController.text = '$hour12:$minute $period';
      });
    }
  }

  String _formatDateForApi(String dateText) {
    final trimmed = dateText.trim();
    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      final y = parsed.year.toString().padLeft(4, '0');
      final m = parsed.month.toString().padLeft(2, '0');
      final d = parsed.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
    return trimmed;
  }

  String _formatTimeForApi(String timeText) {
    final trimmed = timeText.trim();
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(trimmed);
    if (match == null) return trimmed;
    var hour = int.parse(match.group(1)!);
    final minute = match.group(2)!;
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return '${hour.toString().padLeft(2, '0')}:$minute';
  }

  Future<void> _handleConfirmBooking() async {
    if (!_formKey.currentState!.validate()) return;

    final isService = _type == 'service';
    final user = AuthService().currentUser;
    if (!isService &&
        _paymentMethod == 'wallet' &&
        (user?.walletBalance ?? 0) < _totalPrice) {
      setState(() {
        _errorMessage =
            'Insufficient wallet balance. Please add funds or choose another payment method.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final payload = <String, dynamic>{
        if (_type == 'event') 'eventName': _title else 'serviceName': _title,
        if (_type == 'event') 'eventId': _itemId else 'serviceId': _itemId,
        'price': _totalPrice,
        'date': _formatDateForApi(_dateController.text),
        'time': _formatTimeForApi(_timeController.text),
        'quantity': _quantity,
        'paymentMethod': _paymentMethod,
        'customerLocation': _locationController.text.trim(),
        if (_fullAddressController.text.trim().isNotEmpty)
          'fullAddress': _fullAddressController.text.trim(),
        if (_alternatePhoneController.text.trim().isNotEmpty)
          'alternatePhone': _alternatePhoneController.text.trim(),
        if (_ticketType != null) 'ticketType': _ticketType,
        if (isService) 'deferPayment': true,
        if (!isService && _paymentMethod == 'wallet') 'useWallet': true,
        if (!isService && _paymentMethod == 'wallet')
          'walletAmountPaid': _totalPrice,
        if (!isService && _paymentMethod == 'upi')
          'paymentDetails': {'upiId': _upiController.text.trim()},
        if (!isService && _paymentMethod == 'card')
          'paymentDetails': {
            'cardNumber': _cardNumberController.text.trim(),
            'cvv': _cardCvvController.text.trim(),
            'cardLast4': _cardNumberController.text.length >= 4
                ? _cardNumberController.text
                    .substring(_cardNumberController.text.length - 4)
                : '1234',
          },
        if (_promoController.text.trim().isNotEmpty)
          'promoCode': {'code': _promoController.text.trim()},
      };

      await _bookingService.createBooking(payload);

      CartService().clearCart();
      await AuthService().getMe();

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppTheme.successColor.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: AppTheme.successColor,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Booking Confirmed!',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111827),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your reservation has been placed successfully.',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Color(0xFF6B7280),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF111827),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded,
                                size: 14, color: Color(0xFF6B7280)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${_formattedDateLabel()} • ${_timeController.text.trim()}',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Paid',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                            Text(
                              '₹${_totalPrice.toStringAsFixed(0)}',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.go('/customer/bookings');
                      },
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('View My Bookings'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.go('/customer/home');
                      },
                      child: Text(
                        'Back to Home',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(
        color: const Color(0xFF94A3B8),
        fontSize: 13,
      ),
      prefixIcon: Icon(icon, size: 18, color: AppTheme.primaryColor),
      filled: true,
      fillColor: const Color(0xFFF8F8FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.errorColor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final topPadding = MediaQuery.of(context).padding.top;
    final isEvent = _type == 'event';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FC),
        body: Column(
          children: [
            // ── TOP BAR ────────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(12, topPadding + 10, 20, 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppTheme.textColor,
                      size: 24,
                    ),
                    onPressed: () {
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        context.go('/customer/home');
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Checkout',
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textColor,
                            height: 1.15,
                          ),
                        ),
                        Text(
                          'Review and confirm your booking',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: AppTheme.subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── BODY ───────────────────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isEvent) ...[
                        // 1. Soft Lavender Summary Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1EEFA),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: SizedBox(
                                  width: 92,
                                  height: 96,
                                  child: AppNetworkImage(
                                    url: _image,
                                    fit: BoxFit.cover,
                                    errorWidget: Container(
                                      color: const Color(0xFFE4DDFB),
                                      child: const Icon(
                                        Icons.event_rounded,
                                        color: AppTheme.primaryColor,
                                        size: 30,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        'Event',
                                        style: GoogleFonts.poppins(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textColor,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 12.5,
                                          color: AppTheme.subtitleColor,
                                        ),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: Text(
                                            '${_formattedDateLabel()} • ${_timeController.text}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11.5,
                                              color: AppTheme.subtitleColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (_locationController.text
                                        .trim()
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 13,
                                            color: AppTheme.subtitleColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              _locationController.text.trim(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 11.5,
                                                color: AppTheme.subtitleColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 2. Quantity & Total Payable Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color:
                                  AppTheme.borderColor.withValues(alpha: 0.75),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Tickets',
                                        style: GoogleFonts.poppins(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textColor,
                                        ),
                                      ),
                                      Text(
                                        '${_formatCurrency(_unitPrice)} per ticket${_ticketType != null ? ' • $_ticketType' : ''}',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: AppTheme.subtitleColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      _QtyCircleButton(
                                        icon: Icons.remove_rounded,
                                        onTap: _quantity > 1
                                            ? () => setState(() => _quantity--)
                                            : null,
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14),
                                        child: Text(
                                          '$_quantity',
                                          style: GoogleFonts.poppins(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textColor,
                                          ),
                                        ),
                                      ),
                                      _QtyCircleButton(
                                        icon: Icons.add_rounded,
                                        onTap: () =>
                                            setState(() => _quantity++),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 14),
                                child: Divider(
                                  height: 1,
                                  color: AppTheme.borderColor,
                                ),
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Payable',
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textColor,
                                    ),
                                  ),
                                  Text(
                                    _formatCurrency(_totalPrice),
                                    style: GoogleFonts.poppins(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),
                      ] else ...[
                        // Service Booking Details Card (Date, Time, Venue)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color:
                                  AppTheme.borderColor.withValues(alpha: 0.75),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 19,
                                    color: AppTheme.primaryColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Booking Details',
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8F8FC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppTheme.borderColor,
                                  ),
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: InkWell(
                                          borderRadius:
                                              const BorderRadius.horizontal(
                                            left: Radius.circular(12),
                                          ),
                                          onTap: _pickDate,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 13,
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.calendar_today_outlined,
                                                  size: 17,
                                                  color: AppTheme.primaryColor,
                                                ),
                                                const SizedBox(width: 10),
                                                Flexible(
                                                  child: Text(
                                                    _formattedDateLabel(),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: AppTheme.textColor,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const VerticalDivider(
                                        width: 1,
                                        thickness: 1,
                                        color: AppTheme.borderColor,
                                      ),
                                      Expanded(
                                        child: InkWell(
                                          borderRadius:
                                              const BorderRadius.horizontal(
                                            right: Radius.circular(12),
                                          ),
                                          onTap: _pickTime,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 13,
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.access_time_rounded,
                                                  size: 17,
                                                  color: AppTheme.primaryColor,
                                                ),
                                                const SizedBox(width: 10),
                                                Flexible(
                                                  child: Text(
                                                    _timeController.text.trim(),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: AppTheme.textColor,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _buildLocationAndContactFields(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // 3. Promo / Referral Code Row
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.borderColor.withValues(alpha: 0.75),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1EEFA),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.confirmation_number_outlined,
                                color: AppTheme.primaryColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Promo / Referral Code (Optional)',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textColor,
                                    ),
                                  ),
                                  TextFormField(
                                    controller: _promoController,
                                    style: GoogleFonts.poppins(fontSize: 13),
                                    decoration: InputDecoration(
                                      hintText: 'Enter code',
                                      hintStyle: GoogleFonts.poppins(
                                        fontSize: 12.5,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                      isDense: true,
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.only(top: 2),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                if (_promoController.text.trim().isNotEmpty) {
                                  setState(() => _promoApplied = true);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Promo code applied!'),
                                      backgroundColor: AppTheme.primaryColor,
                                    ),
                                  );
                                }
                              },
                              style: TextButton.styleFrom(
                                backgroundColor: const Color(0xFFF1EEFA),
                                foregroundColor: AppTheme.primaryColor,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              child: Text(
                                _promoApplied ? 'Applied' : 'Apply',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (isEvent) ...[
                        const SizedBox(height: 16),

                        // 4. Booking Details Card (Event Date, Time, Address)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color:
                                  AppTheme.borderColor.withValues(alpha: 0.75),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Booking Details',
                                style: GoogleFonts.poppins(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textColor,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _dateController,
                                      readOnly: true,
                                      onTap: _pickDate,
                                      style: GoogleFonts.poppins(fontSize: 13),
                                      decoration: _fieldDecoration(
                                        hint: 'Date',
                                        icon: Icons.calendar_today_outlined,
                                      ),
                                      validator: (val) =>
                                          (val == null || val.trim().isEmpty)
                                              ? 'Select date'
                                              : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _timeController,
                                      readOnly: true,
                                      onTap: _pickTime,
                                      style: GoogleFonts.poppins(fontSize: 13),
                                      decoration: _fieldDecoration(
                                        hint: 'Time',
                                        icon: Icons.access_time_rounded,
                                      ),
                                      validator: (val) =>
                                          (val == null || val.trim().isEmpty)
                                              ? 'Select time'
                                              : null,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildLocationAndContactFields(),
                            ],
                          ),
                        ),
                      ],

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.errorColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.errorColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: GoogleFonts.poppins(
                              color: AppTheme.errorColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      if (_type == 'service') ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppTheme.primaryColor.withOpacity(0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: AppTheme.primaryColor,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'No payment required now. You can pay once the admin approves your service request and sets the final amount.',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    color: AppTheme.textColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        // 5. Payment Method
                        Text(
                          'Payment Method',
                          style: GoogleFonts.poppins(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textColor,
                          ),
                        ),
                        const SizedBox(height: 12),

                      _PaymentOptionCard(
                        value: 'card',
                        groupValue: _paymentMethod,
                        title: 'Credit / Debit Card',
                        subtitle: 'Visa, Mastercard, RuPay',
                        icon: Icons.credit_card_rounded,
                        onChanged: (val) =>
                            setState(() => _paymentMethod = val),
                      ),
                      if (_paymentMethod == 'card') ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color:
                                  AppTheme.borderColor.withValues(alpha: 0.75),
                            ),
                          ),
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _cardNumberController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(16),
                                ],
                                style: GoogleFonts.poppins(fontSize: 13),
                                decoration: _fieldDecoration(
                                  hint: 'Card Number',
                                  icon: Icons.credit_card_rounded,
                                ),
                                validator: (val) {
                                  if (_paymentMethod == 'card' &&
                                      (val == null || val.length < 12)) {
                                    return 'Valid card required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _cardExpiryController,
                                      keyboardType: TextInputType.datetime,
                                      inputFormatters: [
                                        LengthLimitingTextInputFormatter(5),
                                      ],
                                      style: GoogleFonts.poppins(fontSize: 13),
                                      decoration: _fieldDecoration(
                                        hint: 'MM / YY',
                                        icon: Icons.calendar_today_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _cardCvvController,
                                      obscureText: true,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(3),
                                      ],
                                      style: GoogleFonts.poppins(fontSize: 13),
                                      decoration: _fieldDecoration(
                                        hint: 'CVV',
                                        icon: Icons.lock_outline_rounded,
                                      ),
                                      validator: (val) {
                                        if (_paymentMethod == 'card' &&
                                            (val == null || val.length < 3)) {
                                          return 'CVV';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],

                      _PaymentOptionCard(
                        value: 'upi',
                        groupValue: _paymentMethod,
                        title: 'UPI Payment',
                        subtitle: 'GPay, PhonePe, Paytm, etc.',
                        icon: Icons.mobile_friendly_rounded,
                        onChanged: (val) =>
                            setState(() => _paymentMethod = val),
                      ),
                      if (_paymentMethod == 'upi') ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TextFormField(
                            controller: _upiController,
                            style: GoogleFonts.poppins(fontSize: 13),
                            decoration: _fieldDecoration(
                              hint: 'username@upi',
                              icon: Icons.alternate_email_rounded,
                            ),
                            validator: (val) {
                              if (_paymentMethod == 'upi' &&
                                  (val == null || !val.contains('@'))) {
                                return 'Enter valid UPI ID';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],

                      _PaymentOptionCard(
                        value: 'wallet',
                        groupValue: _paymentMethod,
                        title: 'JoyEvents Wallet',
                        subtitle:
                            'Balance: ${_formatCurrency(user?.walletBalance ?? 0)}',
                        icon: Icons.account_balance_wallet_outlined,
                        onChanged: (val) =>
                            setState(() => _paymentMethod = val),
                      ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(context).padding.bottom + 12,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: AppTheme.borderColor, width: 1),
            ),
          ),
          child: (isEvent || _type == 'service')
              ? SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _handleConfirmBooking,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            _type == 'service'
                                ? Icons.send_rounded
                                : Icons.lock_outline_rounded,
                            size: 18,
                          ),
                    label: Text(
                      _isLoading
                          ? 'Processing...'
                          : (_type == 'service'
                              ? 'Request Booking'
                              : 'Pay ${_formatCurrency(_totalPrice)}'),
                      style: GoogleFonts.poppins(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              : Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Payable',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppTheme.subtitleColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          _formatCurrency(_totalPrice),
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryColor,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _handleConfirmBooking,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.lock_outline_rounded,
                                  size: 18),
                          label: Text(
                            _isLoading
                                ? 'Processing...'
                                : 'Pay ${_formatCurrency(_totalPrice)}',
                            style: GoogleFonts.poppins(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _QtyCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _QtyCircleButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFFF1EEFA) : const Color(0xFFF1F5F9),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 17,
          color: enabled ? AppTheme.primaryColor : const Color(0xFF94A3B8),
        ),
      ),
    );
  }
}

class _PaymentOptionCard extends StatelessWidget {
  final String value;
  final String groupValue;
  final String title;
  final String? subtitle;
  final IconData icon;
  final ValueChanged<String> onChanged;

  const _PaymentOptionCard({
    required this.value,
    required this.groupValue,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isSelected ? const Color(0xFFF1EEFA) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: RadioListTile<String>(
          value: value,
          groupValue: groupValue,
          activeColor: AppTheme.primaryColor,
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
          title: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textColor,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppTheme.subtitleColor,
                  ),
                )
              : null,
          secondary: Icon(icon, color: AppTheme.primaryColor),
        ),
      ),
    );
  }
}
