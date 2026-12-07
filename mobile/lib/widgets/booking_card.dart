import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/booking_model.dart';

/// Compact horizontal booking card matching the My Bookings reference layout.
class BookingCard extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onTap;

  const BookingCard({
    super.key,
    required this.booking,
    required this.onTap,
  });

  String _getFormattedDate() {
    final d = booking.date.trim();
    if (d.isEmpty || d.toLowerCase() == 'null' || d.toLowerCase() == 'n/a') {
      return 'Schedule TBD';
    }
    if (d.contains('T')) {
      try {
        final dt = DateTime.parse(d);
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];
        return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
      } catch (_) {
        return d.split('T').first;
      }
    }
    return d;
  }

  String _formatCurrency(double price) {
    final numStr = price.toStringAsFixed(0);
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return numStr.replaceAllMapped(reg, (Match m) => '${m[1]},');
  }

  Color _getStatusBgColor(String status) {
    final s = status.toLowerCase();
    if (s == 'confirmed') return const Color(0xFFDCFCE7);
    if (s == 'completed') return const Color(0xFFEDE9FE);
    if (s == 'pending_approval' ||
        s == 'awaiting_payment' ||
        s == 'pending' ||
        s == 'cancellation_requested') {
      return const Color(0xFFFEF3C7);
    }
    if (s == 'refunded' || s == 'refund_pending') {
      return const Color(0xFFFCE7F3);
    }
    if (s == 'cancelled' || s == 'rejected') return const Color(0xFFFEE2E2);
    return const Color(0xFFF1F5F9);
  }

  Color _getStatusFgColor(String status) {
    final s = status.toLowerCase();
    if (s == 'confirmed') return const Color(0xFF15803D);
    if (s == 'completed') return AppTheme.primaryColor;
    if (s == 'pending_approval' ||
        s == 'awaiting_payment' ||
        s == 'pending' ||
        s == 'cancellation_requested') {
      return const Color(0xFFB45309);
    }
    if (s == 'refunded' || s == 'refund_pending') {
      return const Color(0xFFBE185D);
    }
    if (s == 'cancelled' || s == 'rejected') return const Color(0xFFB91C1C);
    return AppTheme.subtitleColor;
  }

  String _formatStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return 'Confirmed';
      case 'completed':
        return 'Completed';
      case 'pending_approval':
        return 'Pending';
      case 'awaiting_payment':
        return 'Pay Now';
      case 'pending':
        return 'Processing';
      case 'cancellation_requested':
        return 'Cancelling';
      case 'refunded':
        return 'Refunded';
      case 'refund_pending':
        return 'Refunding';
      case 'cancelled':
        return 'Cancelled';
      case 'rejected':
        return 'Rejected';
      default:
        if (status.isEmpty) return 'Confirmed';
        return status[0].toUpperCase() + status.substring(1);
    }
  }

  Widget _buildThumbnailImage() {
    final resolvedUrl = ApiConfig.resolveImageUrl(booking.image);

    return SizedBox(
      width: 78,
      height: 82,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: resolvedUrl.isNotEmpty
            ? Image.network(
                resolvedUrl,
                width: 78,
                height: 82,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildFallbackThumbnail(),
                loadingBuilder: (_, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: const Color(0xFFEDE9FE),
                    child: const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  );
                },
              )
            : _buildFallbackThumbnail(),
      ),
    );
  }

  Widget _buildFallbackThumbnail() {
    return Container(
      width: 78,
      height: 82,
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9FE),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        booking.isEvent
            ? Icons.confirmation_number_rounded
            : Icons.storefront_rounded,
        size: 26,
        color: AppTheme.primaryColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusBg = _getStatusBgColor(booking.status);
    final statusFg = _getStatusFgColor(booking.status);
    final statusLabel = _formatStatusLabel(booking.status);
    final dateStr = _getFormattedDate();
    final location = booking.customerLocation?.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.borderColor.withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF060B28).withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Left Square Thumbnail
                _buildThumbnailImage(),
                const SizedBox(width: 12),

                // 2. Middle Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9FE),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              booking.isEvent ? 'Event' : 'Service',
                              style: GoogleFonts.poppins(
                                color: AppTheme.primaryColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 11,
                                  color: statusFg,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  statusLabel,
                                  style: GoogleFonts.poppins(
                                    color: statusFg,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        booking.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 12,
                            color: AppTheme.subtitleColor,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              dateStr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppTheme.subtitleColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.confirmation_number_outlined,
                            size: 12,
                            color: AppTheme.subtitleColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Qty: ${booking.quantity}',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppTheme.subtitleColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                if (location != null &&
                                    location.isNotEmpty) ...[
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 12.5,
                                    color: AppTheme.subtitleColor,
                                  ),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: Text(
                                      location,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: AppTheme.subtitleColor,
                                      ),
                                    ),
                                  ),
                                ] else
                                  Text(
                                    '₹${_formatCurrency(booking.price)}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (location != null && location.isNotEmpty)
                            Text(
                              '₹${_formatCurrency(booking.price)}',
                              style: GoogleFonts.poppins(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1EEFA),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View Details',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 12,
                                  color: AppTheme.primaryColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
