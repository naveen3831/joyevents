import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/event_model.dart';
import '../../services/auth_service.dart';
import '../../services/event_service.dart';
import '../../services/message_service.dart';
import '../../utils/category_image_mapper.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/contact_bottom_sheet.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;
  final Object? eventModel;

  const EventDetailsScreen({
    super.key,
    required this.eventId,
    this.eventModel,
  });

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  final EventService _eventService = EventService();
  final MessageService _messageService = MessageService();

  EventModel? _event;
  bool _isLoading = true;
  String? _errorMessage;

  String? _selectedTicketType;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    if (widget.eventModel is EventModel) {
      _event = widget.eventModel as EventModel;
      _isLoading = false;
      if (_event!.tickets.isNotEmpty) {
        _selectedTicketType = _event!.tickets.first.type;
      }
    } else {
      _loadEvent();
    }
  }

  Future<void> _loadEvent() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final fetched = await _eventService.getEventById(widget.eventId);
      if (mounted) {
        setState(() {
          _event = fetched;
          if (_event != null && _event!.tickets.isNotEmpty) {
            _selectedTicketType = _event!.tickets.first.type;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  double get _calculatedPrice {
    if (_event == null) return 0.0;
    if (_event!.isTicketed && _selectedTicketType != null) {
      final tier = _event!.tickets.firstWhere(
        (t) => t.type == _selectedTicketType,
        orElse: () => TicketTier(
            type: 'General', price: _event!.price, available: 100, sold: 0),
      );
      return tier.price * _quantity;
    }
    return _event!.price * _quantity;
  }

  String _formatPrice(double price) {
    final numStr = price.toStringAsFixed(0);
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return '₹${numStr.replaceAllMapped(reg, (m) => '${m[1]},')}';
  }

  void _showEnquiryDialog() async {
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    if (user == null) {
      context.push('/login');
      return;
    }
    final result = await ContactBottomSheet.show(
      context: context,
      title: 'Contact Organiser',
      personName: _event?.createdByName ?? 'Organiser',
      description: 'Send a message regarding this event to the organiser.',
      hintText: 'Type your message or questions here...',
      onSend: (message) async {
        await _messageService.sendEnquiry(
          senderName: user.name,
          senderEmail: user.email,
          message: message,
          merchantId: _event?.createdById,
          eventId: _event?.id,
          customerId: user.id,
        );
      },
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enquiry message sent to the organiser!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } else if (result is String && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $result'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _shareEvent() {
    if (_event == null) return;
    final eventUrl = 'https://joyevents.speshway.site/events/${_event!.id}';
    final fullDetails =
        '${_event!.title}\n${_event!.formattedSchedule}\n${_event!.location}\n$eventUrl';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Share Event',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _event!.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppTheme.subtitleColor,
                ),
              ),
              const SizedBox(height: 16),
              _ShareOptionTile(
                icon: Icons.link_rounded,
                title: 'Copy Event Link',
                subtitle: eventUrl,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: eventUrl));
                  Navigator.pop(sheetCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Event link copied to clipboard!'),
                      backgroundColor: AppTheme.primaryColor,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _ShareOptionTile(
                icon: Icons.content_copy_rounded,
                title: 'Copy Full Event Details',
                subtitle: 'Title, date, time, venue & link',
                onTap: () {
                  Clipboard.setData(ClipboardData(text: fullDetails));
                  Navigator.pop(sheetCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Event details copied to clipboard!'),
                      backgroundColor: AppTheme.primaryColor,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _ShareOptionTile(
                icon: Icons.message_outlined,
                title: 'Send Enquiry to Organiser',
                subtitle: 'Ask a question before sharing or booking',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _showEnquiryDialog();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _proceedToCheckout() {
    if (_event == null) return;

    final checkoutPayload = {
      'type': 'event',
      'id': _event!.id,
      'title': _event!.title,
      'price': _calculatedPrice,
      'unitPrice': _calculatedPrice / _quantity,
      'date': _event!.date,
      'time': _event!.time,
      'location': _event!.location,
      'ticketType': _selectedTicketType,
      'quantity': _quantity,
      'image': _event!.mainImage,
    };

    context.push('/customer/checkout', extra: checkoutPayload);
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FC),
        body: Column(
          children: [
            // ── TOP BAR ────────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(16, topPadding + 10, 20, 10),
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
                        context.go('/customer/events');
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Event Details',
                      style: GoogleFonts.poppins(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textColor,
                      ),
                    ),
                  ),
                  if (_event != null) ...[
                    _TopCircleIcon(
                      icon: Icons.share_outlined,
                      onTap: _shareEvent,
                    ),
                    const SizedBox(width: 8),
                    _TopCircleIcon(
                      icon: Icons.favorite_border_rounded,
                      onTap: () => context.push('/customer/favorites'),
                    ),
                  ],
                ],
              ),
            ),

            // ── BODY ───────────────────────────────────────────────────────
            Expanded(
              child: _isLoading
                  ? const LoadingView(message: 'Loading event details...')
                  : _errorMessage != null || _event == null
                      ? ErrorView(
                          message: _errorMessage ?? 'Event not found',
                          onRetry: _loadEvent,
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Inset Rounded Event Banner
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: SizedBox(
                                  height: 210,
                                  width: double.infinity,
                                  child: AppNetworkImage(
                                    url: _event!.mainImage,
                                    fit: BoxFit.cover,
                                    errorWidget: Container(
                                      color: const Color(0xFFEDE9FE),
                                      child: const Center(
                                        child: Icon(
                                          Icons.event_rounded,
                                          size: 56,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Category Chip & Rating
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEDE9FE),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CategoryImageMapper.getCategoryIcon(
                                              _event!.category),
                                          size: 15,
                                          color: AppTheme.primaryColor,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          _event!.category,
                                          style: GoogleFonts.poppins(
                                            color: AppTheme.primaryColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_event!.averageRating > 0)
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 18,
                                          color: AppTheme.warningColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${_event!.averageRating} (${_event!.ratingCount})',
                                          style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                            color: AppTheme.textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              // Title
                              Text(
                                _event!.title,
                                style: GoogleFonts.poppins(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textColor,
                                  height: 1.25,
                                  letterSpacing: -0.3,
                                ),
                              ),

                              if (_event!.description.trim().isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _event!.description.trim(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5,
                                    height: 1.5,
                                    color: AppTheme.subtitleColor,
                                  ),
                                ),
                              ],

                              const SizedBox(height: 20),

                              // Unified Details Card (Date & Time, Venue, Organiser)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppTheme.borderColor
                                        .withValues(alpha: 0.8),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF060B28)
                                          .withValues(alpha: 0.04),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    _DetailRow(
                                      icon: Icons.calendar_today_outlined,
                                      label: 'Date & Time',
                                      value: _event!.formattedSchedule,
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 14),
                                      child: Divider(
                                        height: 1,
                                        color: AppTheme.borderColor,
                                      ),
                                    ),
                                    _DetailRow(
                                      icon: Icons.location_on_outlined,
                                      label: 'Venue',
                                      value: _event!.location.isNotEmpty
                                          ? _event!.location
                                          : 'Venue details provided upon booking',
                                    ),
                                    if (_event!.createdByName != null &&
                                        _event!.createdByName!
                                            .trim()
                                            .isNotEmpty) ...[
                                      const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 14),
                                        child: Divider(
                                          height: 1,
                                          color: AppTheme.borderColor,
                                        ),
                                      ),
                                      _DetailRow(
                                        icon: Icons.person_outline_rounded,
                                        label: 'Organiser',
                                        value: _event!.createdByName!,
                                        trailing: OutlinedButton.icon(
                                          onPressed: _showEnquiryDialog,
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                AppTheme.primaryColor,
                                            side: const BorderSide(
                                              color: AppTheme.primaryColor,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            size: 15,
                                          ),
                                          label: Text(
                                            'Contact',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              // Ticket Selector (if ticketed event)
                              if (_event!.isTicketed &&
                                  _event!.tickets.isNotEmpty) ...[
                                const SizedBox(height: 22),
                                Text(
                                  'Select Ticket Tier',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textColor,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ..._event!.tickets.map((tier) {
                                  final isSelected =
                                      _selectedTicketType == tier.type;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Material(
                                      color: isSelected
                                          ? const Color(0xFFFAF8FF)
                                          : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(
                                          color: isSelected
                                              ? AppTheme.primaryColor
                                              : AppTheme.borderColor,
                                          width: isSelected ? 1.8 : 1,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: RadioListTile<String>(
                                        value: tier.type,
                                        groupValue: _selectedTicketType,
                                        activeColor: AppTheme.primaryColor,
                                        onChanged: (val) {
                                          setState(() {
                                            _selectedTicketType = val;
                                          });
                                        },
                                        title: Text(
                                          tier.type,
                                          style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5,
                                            color: AppTheme.textColor,
                                          ),
                                        ),
                                        subtitle: Text(
                                          '${tier.remaining} remaining',
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: AppTheme.subtitleColor,
                                          ),
                                        ),
                                        secondary: Text(
                                          _formatPrice(tier.price),
                                          style: GoogleFonts.poppins(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],

                              // Quantity Selector
                              const SizedBox(height: 20),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppTheme.borderColor
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Quantity / Tickets',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textColor,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        _QtyIconBtn(
                                          icon: Icons.remove_rounded,
                                          onTap: _quantity > 1
                                              ? () =>
                                                  setState(() => _quantity--)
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
                                        _QtyIconBtn(
                                          icon: Icons.add_rounded,
                                          onTap: () =>
                                              setState(() => _quantity++),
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
          ],
        ),
        bottomNavigationBar: _event == null
            ? null
            : Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  MediaQuery.of(context).padding.bottom + 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: const Border(
                    top: BorderSide(color: AppTheme.borderColor, width: 1),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF060B28).withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Price',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppTheme.subtitleColor,
                          ),
                        ),
                        Text(
                          _formatPrice(_calculatedPrice),
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _proceedToCheckout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.confirmation_number_outlined,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Book Now',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward_rounded, size: 17),
                            ],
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

class _ShareOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShareOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8F8FC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppTheme.borderColor.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFEDE9FE),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppTheme.primaryColor, size: 20),
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textColor,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: AppTheme.subtitleColor,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppTheme.subtitleColor,
        ),
        onTap: onTap,
      ),
    );
  }
}

class _TopCircleIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TopCircleIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.borderColor.withValues(alpha: 0.8),
            ),
          ),
          child: Icon(
            icon,
            color: AppTheme.textColor,
            size: 19,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFF1EEFA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: AppTheme.primaryColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  color: AppTheme.subtitleColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textColor,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

class _QtyIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _QtyIconBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFFEDE9FE) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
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
