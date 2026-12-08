import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/merchant_service.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_view.dart';

class MerchantEventsScreen extends StatefulWidget {
  const MerchantEventsScreen({super.key});

  @override
  State<MerchantEventsScreen> createState() => _MerchantEventsScreenState();
}

class _MerchantEventsScreenState extends State<MerchantEventsScreen> {
  final _merchantService = MerchantService();
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  String? _error;
  List<dynamic> _events = [];
  String _searchQuery = '';
  String _statusFilter = 'All'; // 'All' | 'Live' | 'Upcoming' | 'Draft' | 'Completed'
  String _sortBy = 'Recent'; // 'Recent' | 'Price: Low' | 'Price: High' | 'Attendees'

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _merchantService.getMyEvents(),
        AuthService().getMe(),
      ]);
      if (mounted) {
        setState(() => _events = results[0] as List);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _getEventStatus(Map<dynamic, dynamic> evt) {
    final isLive = evt['live'] == true;
    final status = evt['status']?.toString().toLowerCase() ?? '';
    final dateStr = evt['datetime']?.toString() ??
        evt['date']?.toString() ??
        evt['startDate']?.toString() ??
        '';

    DateTime? evtDate;
    if (dateStr.isNotEmpty) {
      try {
        evtDate = DateTime.parse(dateStr);
      } catch (_) {}
    }

    if (!isLive) return 'Draft';
    if (status == 'completed' ||
        (evtDate != null &&
            evtDate.isBefore(DateTime.now().subtract(const Duration(days: 1))))) {
      return 'Completed';
    }
    if (status == 'upcoming' ||
        (evtDate != null && evtDate.isAfter(DateTime.now()))) {
      return 'Upcoming';
    }
    return 'Live';
  }

  double _eventPrice(Map<dynamic, dynamic> evt) {
    final numPrice = evt['price'] ?? evt['basePrice'];
    return (numPrice is num)
        ? numPrice.toDouble()
        : double.tryParse(numPrice?.toString() ?? '0') ?? 0.0;
  }

  List<dynamic> get _filteredEvents {
    final list = _events.where((evt) {
      final map = evt is Map ? evt : <dynamic, dynamic>{};
      final title = map['title']?.toString().toLowerCase() ?? '';
      final location = map['location']?.toString().toLowerCase() ?? '';
      final category = map['category']?.toString().toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();

      final matchesQuery = query.isEmpty ||
          title.contains(query) ||
          location.contains(query) ||
          category.contains(query);

      final status = _getEventStatus(map);
      bool matchesStatus = true;
      if (_statusFilter == 'Live') {
        matchesStatus = map['live'] == true;
      } else if (_statusFilter == 'Upcoming') {
        matchesStatus = status == 'Upcoming';
      } else if (_statusFilter == 'Draft') {
        matchesStatus = map['live'] != true;
      } else if (_statusFilter == 'Completed') {
        matchesStatus = status == 'Completed';
      }

      return matchesQuery && matchesStatus;
    }).toList();

    if (_sortBy == 'Price: Low') {
      list.sort((a, b) => _eventPrice(a as Map).compareTo(_eventPrice(b as Map)));
    } else if (_sortBy == 'Price: High') {
      list.sort((a, b) => _eventPrice(b as Map).compareTo(_eventPrice(a as Map)));
    } else if (_sortBy == 'Attendees') {
      list.sort((a, b) {
        final ca = ((a as Map)['attendeesCount'] as num?)?.toInt() ?? 0;
        final cb = ((b as Map)['attendeesCount'] as num?)?.toInt() ?? 0;
        return cb.compareTo(ca);
      });
    }

    return list;
  }

  int _countForStatus(String filterName) {
    if (filterName == 'All') return _events.length;
    return _events.where((evt) {
      final map = evt is Map ? evt : <dynamic, dynamic>{};
      final st = _getEventStatus(map);
      if (filterName == 'Live') return map['live'] == true;
      if (filterName == 'Upcoming') return st == 'Upcoming';
      if (filterName == 'Draft') return map['live'] != true;
      if (filterName == 'Completed') return st == 'Completed';
      return true;
    }).length;
  }

  Future<void> _confirmDeleteEvent(String id, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Event?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Text(
          'Are you sure you want to delete "$title"? This action cannot be undone.',
          style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.subtitleColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await _merchantService.deleteEvent(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Event deleted'),
              backgroundColor: AppTheme.primaryColor,
            ),
          );
          _loadEvents();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  void _openSortSheet() {
    const options = ['Recent', 'Price: Low', 'Price: High', 'Attendees'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sort Events',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor,
                ),
              ),
              const SizedBox(height: 10),
              ...options.map((opt) {
                final selected = _sortBy == opt;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    opt,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppTheme.primaryColor : AppTheme.textColor,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check_rounded, color: AppTheme.primaryColor)
                      : null,
                  onTap: () {
                    setState(() => _sortBy = opt);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredEvents;
    final totalCount = _countForStatus('All');
    final liveCount = _countForStatus('Live');
    final upcomingCount = _countForStatus('Upcoming');
    final draftCount = _countForStatus('Draft');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FC),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // 1. Top Brand Bar (same logo & branding as Dashboard)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/images/eventoza_logo.png',
                        width: 30,
                        height: 30,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'EVENTOZA',
                      style: GoogleFonts.poppins(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textColor,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const Spacer(),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => context.push('/merchant/notifications'),
                            child: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                size: 18,
                                color: AppTheme.textColor,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 3,
                          top: 3,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF6D28D9),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Title + Create Event Button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Events',
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textColor,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Create, update and manage your events',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: AppTheme.subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await context.push('/merchant/create-event');
                        _loadEvents();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: Text(
                        'Create Event',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 3. 4 Summary Stat Cards
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _MiniStatCard(
                        bgColor: const Color(0xFFF3EEFE),
                        icon: Icons.calendar_today_outlined,
                        iconColor: const Color(0xFF5B21B6),
                        count: '$totalCount',
                        label: 'Total',
                        onTap: () => setState(() => _statusFilter = 'All'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStatCard(
                        bgColor: const Color(0xFFE8F8F0),
                        icon: Icons.play_circle_outline_rounded,
                        iconColor: const Color(0xFF10B981),
                        count: '$liveCount',
                        label: 'Live',
                        onTap: () => setState(() => _statusFilter = 'Live'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStatCard(
                        bgColor: const Color(0xFFF3EEFE),
                        icon: Icons.access_time_rounded,
                        iconColor: const Color(0xFF6D28D9),
                        count: '$upcomingCount',
                        label: 'Upcoming',
                        onTap: () => setState(() => _statusFilter = 'Upcoming'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStatCard(
                        bgColor: const Color(0xFFFEF4EE),
                        icon: Icons.description_outlined,
                        iconColor: const Color(0xFFEA580C),
                        count: '$draftCount',
                        label: 'Draft',
                        onTap: () => setState(() => _statusFilter = 'Draft'),
                      ),
                    ),
                  ],
                ),
              ),

              // 4. Search Bar + Filter Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (val) =>
                            setState(() => _searchQuery = val.trim()),
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          color: AppTheme.textColor,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search events...',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: const Color(0xFF94A3B8),
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 19,
                            color: AppTheme.subtitleColor,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 17,
                                    color: AppTheme.subtitleColor,
                                  ),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppTheme.primaryColor,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _openSortSheet,
                        child: Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Icon(
                            Icons.filter_alt_outlined,
                            size: 19,
                            color: AppTheme.textColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 5. Filter Chips Bar
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _buildFilterChip('All'),
                    const SizedBox(width: 7),
                    _buildFilterChip('Live'),
                    const SizedBox(width: 7),
                    _buildFilterChip('Upcoming'),
                    const SizedBox(width: 7),
                    _buildFilterChip('Draft'),
                    const SizedBox(width: 7),
                    _buildFilterChip('Completed'),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 6. Events List
              Expanded(
                child: _loading
                    ? const LoadingView()
                    : _error != null
                        ? _buildError()
                        : _events.isEmpty
                            ? const EmptyState(
                                icon: Icons.event_outlined,
                                title: 'No Events Yet',
                                message:
                                    'Create your first event to start accepting attendees.',
                              )
                            : filtered.isEmpty
                                ? _buildNoResultsView()
                                : RefreshIndicator(
                                    onRefresh: _loadEvents,
                                    color: AppTheme.primaryColor,
                                    child: ListView.separated(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        2,
                                        16,
                                        24,
                                      ),
                                      itemCount: filtered.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 10),
                                      itemBuilder: (context, i) {
                                        final evtMap = filtered[i] is Map
                                            ? Map<String, dynamic>.from(
                                                filtered[i] as Map)
                                            : <String, dynamic>{};
                                        final id = evtMap['_id']?.toString() ??
                                            evtMap['id']?.toString() ??
                                            '';
                                        final title =
                                            evtMap['title']?.toString() ?? 'Event';
                                        return _EventCard(
                                          event: evtMap,
                                          computedStatus:
                                              _getEventStatus(evtMap),
                                          onRefresh: _loadEvents,
                                          onEdit: () async {
                                            await context.push(
                                              '/merchant/edit-event/$id',
                                              extra: evtMap,
                                            );
                                            _loadEvents();
                                          },
                                          onDuplicate: () async {
                                            final copy =
                                                Map<String, dynamic>.from(evtMap)
                                                  ..remove('_id')
                                                  ..remove('id')
                                                  ..['title'] = '$title (Copy)'
                                                  ..['live'] = false;
                                            await context.push(
                                              '/merchant/create-event',
                                              extra: copy,
                                            );
                                            _loadEvents();
                                          },
                                          onDelete: () =>
                                              _confirmDeleteEvent(id, title),
                                        );
                                      },
                                    ),
                                  ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _statusFilter == label;
    final count = _countForStatus(label);

    return Material(
      color: isSelected ? AppTheme.primaryColor : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => setState(() => _statusFilter = label),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryColor
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: RichText(
            text: TextSpan(
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: isSelected ? Colors.white : AppTheme.textColor,
              ),
              children: [
                TextSpan(
                  text: '$label ',
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text: '($count)',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.9)
                        : AppTheme.subtitleColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoResultsView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.tintVioletBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 36,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No Matching Events',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'No events matched your search or status filter criteria.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: AppTheme.subtitleColor,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                _searchCtrl.clear();
                setState(() {
                  _searchQuery = '';
                  _statusFilter = 'All';
                });
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.primaryColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Reset Filters',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: AppTheme.errorColor,
          ),
          const SizedBox(height: 12),
          Text(
            _error ?? 'Failed to load events',
            style: GoogleFonts.poppins(
              color: AppTheme.subtitleColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadEvents,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final Color bgColor;
  final IconData icon;
  final Color iconColor;
  final String count;
  final String label;
  final VoidCallback onTap;

  const _MiniStatCard({
    required this.bgColor,
    required this.icon,
    required this.iconColor,
    required this.count,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(height: 4),
              Text(
                count,
                style: GoogleFonts.poppins(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textColor,
                  height: 1.1,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.subtitleColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final Map<String, dynamic> event;
  final String computedStatus;
  final VoidCallback onRefresh;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  const _EventCard({
    required this.event,
    required this.computedStatus,
    required this.onRefresh,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final id = event['_id']?.toString() ?? event['id']?.toString() ?? '';
    final title = event['title']?.toString() ?? 'Event Title';
    final isLive = event['live'] == true;
    final numPrice = event['price'] ?? event['basePrice'];
    final price = (numPrice is num)
        ? numPrice.toDouble()
        : double.tryParse(numPrice?.toString() ?? '0') ?? 0.0;
    final attendees = (event['attendeesCount'] as num?)?.toInt() ?? 0;
    final location = event['location']?.toString().trim() ?? '';
    final rawImage =
        (event['image'] ?? event['coverImage'] ?? event['imageUrl'])
            ?.toString();
    final imageUrl = ApiConfig.resolveImageUrl(rawImage);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () async {
            await context.push('/merchant/event-details/$id', extra: event);
            onRefresh();
          },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left Thumbnail (clean, no overlay badge)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 92,
                    height: 74,
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _buildPlaceholderBanner(),
                          )
                        : _buildPlaceholderBanner(),
                  ),
                ),

                const SizedBox(width: 11),

                // Middle Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatusPill(isLive, computedStatus),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor,
                          height: 1.2,
                        ),
                      ),
                      if (location.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 13,
                              color: AppTheme.primaryColor,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                location,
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
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            price > 0 ? formatINR(price) : 'Free',
                            style: GoogleFonts.poppins(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F8FC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.people_outline_rounded,
                                  size: 12,
                                  color: AppTheme.subtitleColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '$attendees',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Right 3-Dot Action Menu
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: AppTheme.subtitleColor,
                  ),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit();
                    } else if (value == 'duplicate') {
                      onDuplicate();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppTheme.textColor,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Edit',
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'duplicate',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.copy_outlined,
                            size: 18,
                            color: AppTheme.textColor,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Duplicate',
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppTheme.errorColor,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Delete',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppTheme.errorColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill(bool isLive, String computedStatus) {
    final Color bgColor;
    final Color textColor;
    final String label;

    if (!isLive) {
      bgColor = const Color(0xFFFEF3C7);
      textColor = const Color(0xFFD97706);
      label = 'Draft';
    } else if (computedStatus == 'Completed') {
      bgColor = const Color(0xFFF1F5F9);
      textColor = const Color(0xFF475569);
      label = 'Completed';
    } else {
      bgColor = const Color(0xFFDCFCE7);
      textColor = const Color(0xFF16A34A);
      label = '• Live';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildPlaceholderBanner() {
    return Container(
      color: AppTheme.tintVioletBg,
      child: const Center(
        child: Icon(
          Icons.event_rounded,
          size: 28,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }
}
