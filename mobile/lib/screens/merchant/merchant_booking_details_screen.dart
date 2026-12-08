import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_theme.dart';
import '../../services/merchant_service.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/loading_view.dart';

class MerchantBookingDetailsScreen extends StatefulWidget {
  final String bookingId;
  final dynamic initialData;

  const MerchantBookingDetailsScreen({
    super.key,
    required this.bookingId,
    this.initialData,
  });

  @override
  State<MerchantBookingDetailsScreen> createState() =>
      _MerchantBookingDetailsScreenState();
}

class _MerchantBookingDetailsScreenState
    extends State<MerchantBookingDetailsScreen> {
  final _merchantService = MerchantService();
  late Map<String, dynamic> _booking;
  bool _actionLoading = false;

  @override
  void initState() {
    super.initState();
    _booking = (widget.initialData is Map<String, dynamic>)
        ? Map<String, dynamic>.from(widget.initialData as Map<String, dynamic>)
        : {};
  }

  String get _status => _booking['status']?.toString() ?? 'pending';

  Color _statusFg(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'accepted':
        return const Color(0xFF16A34A);
      case 'pending':
      case 'pending_approval':
        return const Color(0xFFD97706);
      case 'awaiting payment':
      case 'awaiting_payment':
        return AppTheme.primaryColor;
      case 'cancelled':
        return const Color(0xFFDC2626);
      case 'completed':
        return const Color(0xFF2563EB);
      default:
        return AppTheme.subtitleColor;
    }
  }

  Color _statusBg(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'accepted':
        return const Color(0xFFDCFCE7);
      case 'pending':
      case 'pending_approval':
        return const Color(0xFFFEF3C7);
      case 'awaiting payment':
      case 'awaiting_payment':
        return const Color(0xFFEDE9FE);
      case 'cancelled':
        return const Color(0xFFFEE2E2);
      case 'completed':
        return const Color(0xFFDBEAFE);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'accepted':
      case 'completed':
        return Icons.check_circle_outline_rounded;
      case 'pending':
      case 'pending_approval':
        return Icons.hourglass_top_rounded;
      case 'awaiting payment':
      case 'awaiting_payment':
        return Icons.payments_outlined;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.info_outline_rounded;
    }
  }

  String _formatStatus(String status) {
    final cleaned = status.replaceAll('_', ' ').trim();
    if (cleaned.isEmpty) return 'Pending';
    return cleaned
        .split(' ')
        .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
        .join(' ');
  }

  String _formatDate(String raw) {
    if (raw.trim().isEmpty) return '';
    try {
      final d = DateTime.parse(raw);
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
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    } catch (_) {
      return raw;
    }
  }

  Future<void> _doAction(String action) async {
    setState(() => _actionLoading = true);
    try {
      final id = widget.bookingId;
      switch (action) {
        case 'approve':
          await _showApproveModal();
          break;
        case 'accept':
          await _merchantService.updateBookingStatus(id, 'accepted');
          if (mounted) {
            setState(() => _booking = {..._booking, 'status': 'accepted'});
          }
          break;
        case 'complete':
          await _merchantService.completeBooking(id);
          if (mounted) {
            setState(() => _booking = {..._booking, 'status': 'completed'});
          }
          break;
        case 'cancel':
          final confirm = await _showConfirmDialog(
            'Cancel Booking',
            'Are you sure you want to cancel this booking?',
          );
          if (confirm == true) {
            await _merchantService.updateBookingStatus(id, 'cancelled');
            if (mounted) {
              setState(() => _booking = {..._booking, 'status': 'cancelled'});
            }
          }
          break;
      }
      if (mounted && action != 'approve' && action != 'cancel') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking ${action}d successfully'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _showApproveModal() async {
    final advanceCtrl = TextEditingController(text: '30');
    final confirmData = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Approve Booking',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.textColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Set advance payment percentage',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppTheme.subtitleColor,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: advanceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Advance Percentage (%)',
                prefixIcon: Icon(Icons.percent_rounded),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx, {
                        'advancePercentage':
                            int.tryParse(advanceCtrl.text.trim()) ?? 30,
                      });
                    },
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    advanceCtrl.dispose();

    if (confirmData != null) {
      await _merchantService.approveBooking(widget.bookingId, confirmData);
      if (mounted) {
        setState(() => _booking = {..._booking, 'status': 'awaiting payment'});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking approved — awaiting customer payment'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    }
  }

  Future<bool?> _showConfirmDialog(String title, String message) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Text(
          message,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: AppTheme.subtitleColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = _booking['customer'] is Map
        ? Map<String, dynamic>.from(_booking['customer'] as Map)
        : <String, dynamic>{};
    final customerName = (customer['name']?.toString() ?? 'Customer').trim();
    final customerInitial =
        customerName.isNotEmpty ? customerName[0].toUpperCase() : 'C';
    final customerEmail = (customer['email']?.toString() ?? '').trim();

    final event = _booking['event'] as Map<String, dynamic>?;
    final service = _booking['service'] as Map<String, dynamic>?;
    final itemTitle = event?['title']?.toString() ??
        service?['name']?.toString() ??
        _booking['eventName']?.toString() ??
        _booking['serviceName']?.toString() ??
        _booking['eventTitle']?.toString() ??
        _booking['serviceTitle']?.toString() ??
        'Booking';

    final total = (_booking['price'] as num?)?.toDouble() ?? 0.0;
    final paymentMethod =
        _formatStatus(_booking['paymentMethod']?.toString() ?? '');
    final paymentStatus =
        _formatStatus(_booking['paymentStatus']?.toString() ?? '');
    final location = (_booking['customerLocation'] ??
            _booking['location'] ??
            event?['location'] ??
            '')
        .toString()
        .trim();

    final bookingId = widget.bookingId.length > 8
        ? '#${widget.bookingId.substring(widget.bookingId.length - 8).toUpperCase()}'
        : '#${widget.bookingId}';

    final scheduleStr = _formatDate(
      (_booking['datetime'] ??
              _booking['eventDate'] ??
              _booking['date'] ??
              '')
          .toString(),
    );
    final bookedOnStr = _formatDate(_booking['createdAt']?.toString() ?? '');

    final fg = _statusFg(_status);
    final bg = _statusBg(_status);
    final statusLower = _status.toLowerCase();
    final hasActions = statusLower != 'completed' && statusLower != 'cancelled';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FC),
        body: _actionLoading
            ? const LoadingView()
            : SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // 1. Clean Top Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => context.pop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: AppTheme.textColor,
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              'Booking Details',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textColor,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1EEFA),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              bookingId,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 2. Scrollable Content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Status Summary Card
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFEEF2F6),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      _statusIcon(_status),
                                      color: fg,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _formatStatus(_status),
                                          style: GoogleFonts.poppins(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: fg,
                                          ),
                                        ),
                                        Text(
                                          itemTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            color: AppTheme.subtitleColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    formatINR(total),
                                    style: GoogleFonts.poppins(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Customer Card
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFEEF2F6),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFF1EEFA),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      customerInitial,
                                      style: GoogleFonts.poppins(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Customer',
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            color: AppTheme.subtitleColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          customerName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textColor,
                                          ),
                                        ),
                                        if (customerEmail.isNotEmpty)
                                          Text(
                                            customerEmail,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: AppTheme.subtitleColor,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Booking Details Card
                            _SectionCard(
                              title: 'Booking Details',
                              children: [
                                _InfoRow(
                                  icon: Icons.confirmation_number_outlined,
                                  label: 'Booking ID',
                                  value: bookingId,
                                ),
                                _InfoRow(
                                  icon: Icons.event_outlined,
                                  label: 'Item',
                                  value: itemTitle,
                                ),
                                if (scheduleStr.isNotEmpty)
                                  _InfoRow(
                                    icon: Icons.calendar_today_outlined,
                                    label: 'Scheduled Date',
                                    value: scheduleStr,
                                  ),
                                if (bookedOnStr.isNotEmpty)
                                  _InfoRow(
                                    icon: Icons.history_rounded,
                                    label: 'Booked On',
                                    value: bookedOnStr,
                                  ),
                                if (location.isNotEmpty)
                                  _InfoRow(
                                    icon: Icons.location_on_outlined,
                                    label: 'Location',
                                    value: location,
                                  ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Payment Summary Card
                            _SectionCard(
                              title: 'Payment',
                              children: [
                                _InfoRow(
                                  icon: Icons.currency_rupee_rounded,
                                  label: 'Total Amount',
                                  value: formatINR(total),
                                ),
                                if (_booking['paymentMethod'] != null &&
                                    _booking['paymentMethod']
                                        .toString()
                                        .trim()
                                        .isNotEmpty)
                                  _InfoRow(
                                    icon: Icons.payment_outlined,
                                    label: 'Payment Method',
                                    value: paymentMethod,
                                  ),
                                if (_booking['paymentStatus'] != null &&
                                    _booking['paymentStatus']
                                        .toString()
                                        .trim()
                                        .isNotEmpty)
                                  _InfoRow(
                                    icon: Icons.receipt_long_outlined,
                                    label: 'Payment Status',
                                    value: paymentStatus,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 3. Sticky Action Bar
                    if (hasActions)
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            top: BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: _buildActionButtons(),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildActionButtons() {
    final status = _status.toLowerCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status == 'pending')
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () => _doAction('approve'),
              icon: const Icon(
                Icons.check_circle_outline_rounded,
                size: 18,
              ),
              label: Text(
                'Approve Booking',
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        if (status == 'awaiting payment' || status == 'awaiting_payment')
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EEFA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Waiting for customer to complete payment.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
        if (status == 'confirmed' || status == 'accepted')
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () => _doAction('complete'),
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: Text(
                'Mark as Completed',
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            onPressed: () => _doAction('cancel'),
            icon: const Icon(
              Icons.cancel_outlined,
              size: 18,
              color: AppTheme.errorColor,
            ),
            label: Text(
              'Cancel Booking',
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.errorColor,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.errorColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      spaced.add(children[i]);
      if (i < children.length - 1) {
        spaced.add(const Divider(height: 1, color: Color(0xFFF1F5F9)));
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEF2F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 6),
          ...spaced,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF1EEFA),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 17, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppTheme.subtitleColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
