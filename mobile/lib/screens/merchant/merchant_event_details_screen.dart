import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/merchant_service.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/loading_view.dart';

class MerchantEventDetailsScreen extends StatefulWidget {
  final String eventId;
  final dynamic initialData;

  const MerchantEventDetailsScreen({
    super.key,
    required this.eventId,
    this.initialData,
  });

  @override
  State<MerchantEventDetailsScreen> createState() =>
      _MerchantEventDetailsScreenState();
}

class _MerchantEventDetailsScreenState
    extends State<MerchantEventDetailsScreen> {
  final _merchantService = MerchantService();
  late Map<String, dynamic> _event;
  bool _liveLoading = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _event = (widget.initialData is Map<String, dynamic>)
        ? Map<String, dynamic>.from(widget.initialData as Map<String, dynamic>)
        : {};
  }

  Future<void> _toggleLive() async {
    final currentLive = _event['live'] == true;
    setState(() {
      _liveLoading = true;
      _event = {..._event, 'live': !currentLive};
    });
    try {
      await _merchantService.toggleEventLive(widget.eventId, !currentLive);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              !currentLive ? 'Event is now LIVE' : 'Event set to Draft',
            ),
            backgroundColor:
                !currentLive ? AppTheme.successColor : AppTheme.warningColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _event = {..._event, 'live': currentLive});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _liveLoading = false);
      }
    }
  }

  Future<void> _deleteEvent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Event',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Text(
          'Are you sure you want to delete this event? This cannot be undone.',
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: AppTheme.subtitleColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _deleting = true);
    try {
      await _merchantService.deleteEvent(widget.eventId);
      if (mounted) {
        context.pop(true);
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
      if (mounted) setState(() => _deleting = false);
    }
  }

  String _formatEventType(String raw) {
    if (raw.trim().isEmpty) return '';
    final spaced = raw.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (m) => '${m[1]} ${m[2]}',
    );
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  String _formatDate(String raw) {
    if (raw.trim().isEmpty) return 'Not scheduled';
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

  @override
  Widget build(BuildContext context) {
    final title = _event['title']?.toString() ?? 'Event';
    final isLive = _event['live'] == true;
    final imageUrl = ApiConfig.resolveImageUrl(_event['image']?.toString());
    final rawDate =
        _event['date']?.toString() ?? _event['datetime']?.toString() ?? '';
    final formattedDate = _formatDate(rawDate);
    final location = (_event['location']?.toString() ?? '').trim();
    final price = (_event['price'] as num?)?.toDouble() ?? 0.0;
    final description = (_event['description']?.toString() ?? '').trim();
    final maxAttendees = (_event['maxAttendees'] as num?)?.toInt() ?? 0;
    final attendeesCount = (_event['attendeesCount'] as num?)?.toInt() ?? 0;
    final category = (_event['category']?.toString() ?? '').trim();
    final eventType =
        _formatEventType(_event['eventType']?.toString() ?? '');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FC),
        body: _deleting
            ? const LoadingView()
            : SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // 1. Clean Top Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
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
                              'Event Details',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textColor,
                              ),
                            ),
                          ),
                          _HeaderActionCircle(
                            icon: Icons.notifications_none_rounded,
                            color: AppTheme.textColor,
                            onTap: () => context.push('/merchant/notifications'),
                          ),
                        ],
                      ),
                    ),

                    // 2. Scrollable Body
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Inset Rounded Hero Image
                            ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: SizedBox(
                                height: 195,
                                width: double.infinity,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    imageUrl.isNotEmpty
                                        ? Image.network(
                                            imageUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                _placeholderBanner(),
                                          )
                                        : _placeholderBanner(),
                                    Positioned(
                                      top: 12,
                                      left: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isLive
                                              ? const Color(0xFF16A34A)
                                              : const Color(0xFFF59E0B),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          isLive ? '• Live' : 'Draft',
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Visibility / Live Toggle Card
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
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
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: (isLive
                                              ? AppTheme.successColor
                                              : AppTheme.warningColor)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      isLive
                                          ? Icons.visibility_rounded
                                          : Icons.visibility_off_rounded,
                                      color: isLive
                                          ? AppTheme.successColor
                                          : AppTheme.warningColor,
                                      size: 19,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isLive
                                              ? 'Event is LIVE'
                                              : 'Event is Draft',
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: isLive
                                                ? AppTheme.successColor
                                                : AppTheme.warningColor,
                                          ),
                                        ),
                                        Text(
                                          isLive
                                              ? 'Visible to customers'
                                              : 'Not visible to customers',
                                          style: GoogleFonts.poppins(
                                            fontSize: 11.5,
                                            color: AppTheme.subtitleColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _liveLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Switch.adaptive(
                                          value: isLive,
                                          onChanged: (_) => _toggleLive(),
                                          activeTrackColor:
                                              AppTheme.successColor,
                                        ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Separate Active / Inactive Visibility Card
                            StatefulBuilder(
                              builder: (ctx, setLocalState) {
                                final isActive = _event['isActive'] != false;
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? AppTheme.primaryColor
                                                  .withValues(alpha: 0.12)
                                              : const Color(0xFFF1F5F9),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          isActive
                                              ? Icons.check_circle_outline_rounded
                                              : Icons.visibility_off_outlined,
                                          size: 20,
                                          color: isActive
                                              ? AppTheme.primaryColor
                                              : AppTheme.subtitleColor,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isActive
                                                  ? 'Event is Active'
                                                  : 'Event is Inactive',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: isActive
                                                    ? AppTheme.primaryColor
                                                    : AppTheme.subtitleColor,
                                              ),
                                            ),
                                            Text(
                                              isActive
                                                  ? 'Shown to customers'
                                                  : 'Hidden from customers',
                                              style: GoogleFonts.poppins(
                                                fontSize: 11.5,
                                                color: AppTheme.subtitleColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Switch.adaptive(
                                        value: isActive,
                                        activeTrackColor: AppTheme.primaryColor,
                                        onChanged: (val) async {
                                          setLocalState(() {
                                            _event['isActive'] = val;
                                          });
                                          try {
                                            await ApiService().dio.put(
                                              '/api/events/${_event['_id'] ?? _event['id']}',
                                              data: {'isActive': val},
                                            );
                                          } catch (_) {
                                            setLocalState(() {
                                              _event['isActive'] = !val;
                                            });
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 16),

                            // Badges + Event Title
                            if (category.isNotEmpty || eventType.isNotEmpty) ...[
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (category.isNotEmpty)
                                    _badge(
                                      category,
                                      const Color(0xFFF1EEFA),
                                      AppTheme.primaryColor,
                                    ),
                                  if (eventType.isNotEmpty)
                                    _badge(
                                      eventType,
                                      const Color(0xFFFFF4ED),
                                      const Color(0xFFEA580C),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                            ],

                            Text(
                              title,
                              style: GoogleFonts.poppins(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textColor,
                                letterSpacing: -0.4,
                                height: 1.2,
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Grouped Event Metadata Card
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFEEF2F6),
                                ),
                              ),
                              child: Column(
                                children: [
                                  _InfoTile(
                                    icon: Icons.calendar_today_outlined,
                                    label: 'Date',
                                    value: formattedDate,
                                  ),
                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                  _InfoTile(
                                    icon: Icons.location_on_outlined,
                                    label: 'Location',
                                    value: location.isNotEmpty
                                        ? location
                                        : 'Not specified',
                                  ),
                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                  _InfoTile(
                                    icon: Icons.currency_rupee_rounded,
                                    label: 'Base Price',
                                    value:
                                        price > 0 ? formatINR(price) : 'Free',
                                  ),
                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                  _InfoTile(
                                    icon: Icons.people_outline_rounded,
                                    label: 'Attendees',
                                    value: '$attendeesCount / $maxAttendees',
                                  ),
                                ],
                              ),
                            ),

                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFEEF2F6),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Description',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      description,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        color: const Color(0xFF475569),
                                        height: 1.55,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // 3. Sticky Bottom Action Bar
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
                        child: Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 46,
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await context.push(
                                      '/merchant/edit-event/${widget.eventId}',
                                      extra: _event,
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.primaryColor,
                                    side: const BorderSide(
                                      color: AppTheme.primaryColor,
                                      width: 1.3,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    'Edit Event',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SizedBox(
                                height: 46,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.errorColor,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _deleteEvent,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    'Delete',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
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
                  ],
                ),
              ),
      ),
    );
  }

  Widget _placeholderBanner() {
    return Container(
      color: AppTheme.tintVioletBg,
      child: const Center(
        child: Icon(
          Icons.event_rounded,
          size: 52,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _HeaderActionCircle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _HeaderActionCircle({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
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
            width: 36,
            height: 36,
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
                    fontWeight: FontWeight.w500,
                    color: AppTheme.subtitleColor,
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
