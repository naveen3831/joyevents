import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_theme.dart';
import '../../models/event_filter_model.dart';
import '../../models/event_model.dart';
import '../../services/cart_service.dart';
import '../../services/event_service.dart';
import '../../services/merchant_service.dart';
import '../../utils/category_image_mapper.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/event_filter_bottom_sheet.dart';
import '../../widgets/loading_view.dart';

/// Browse Events screen matching the clean 2-column card grid layout.
class BrowseEventsScreen extends StatefulWidget {
  const BrowseEventsScreen({super.key});

  @override
  State<BrowseEventsScreen> createState() => _BrowseEventsScreenState();
}

class _BrowseEventsScreenState extends State<BrowseEventsScreen> {
  final EventService _eventService = EventService();
  final TextEditingController _searchController = TextEditingController();

  List<EventModel> _allEvents = [];
  List<EventModel> _filteredEvents = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedCategory = 'All';
  EventFilterModel _currentFilter = const EventFilterModel();

  List<Map<String, dynamic>> _categoriesList = [
    {'name': 'All'},
    {'name': 'Sports'},
    {'name': 'Music'},
    {'name': 'Wedding'},
    {'name': 'Corporate'},
    {'name': 'Birthday'},
    {'name': 'Cricket'},
    {'name': 'Festival'},
    {'name': 'Catering'},
    {'name': 'Photography'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchEvents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      final rawCats = await MerchantService().getCategories(type: 'event');
      if (rawCats.isNotEmpty && mounted) {
        final List<Map<String, dynamic>> loaded = [
          {'name': 'All'}
        ];
        for (var c in rawCats) {
          if (c is Map && c.containsKey('name')) {
            final name = c['name'].toString();
            if (name.toLowerCase() != 'all') {
              loaded.add({
                'name': name,
                'imageUrl': c['imageUrl']?.toString(),
              });
            }
          }
        }
        setState(() {
          _categoriesList = loaded;
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchEvents() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _eventService.getEvents();
      if (mounted) {
        setState(() {
          _allEvents = list;
          _applyFilters();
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

  void _applyFilters() {
    setState(() {
      _filteredEvents = _currentFilter.applyTo(
        _allEvents,
        searchQuery: _searchController.text.trim(),
        category: _selectedCategory,
      );
    });
  }

  void _resetAllFilters() {
    _searchController.clear();
    setState(() {
      _selectedCategory = 'All';
      _currentFilter = const EventFilterModel();
      _applyFilters();
    });
  }

  List<String> _extractAvailableLocations() {
    final Set<String> locs = {'All Locations'};
    for (final e in _allEvents) {
      final loc = e.location.trim();
      if (loc.isNotEmpty &&
          loc.toLowerCase() != 'null' &&
          loc.toLowerCase() != 'n/a') {
        final parts = loc.split(',');
        final cityName = parts[0].trim();
        if (cityName.isNotEmpty) {
          locs.add(cityName);
        }
      }
    }
    return locs.toList();
  }

  double _extractMaxPrice() {
    double maxP = 0;
    for (final e in _allEvents) {
      if (e.price > maxP) maxP = e.price;
    }
    return maxP;
  }

  void _openFilterBottomSheet() async {
    final result = await showModalBottomSheet<EventFilterModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => EventFilterBottomSheet(
        currentFilter: _currentFilter,
        availableLocations: _extractAvailableLocations(),
        maxPriceAvailable: _extractMaxPrice(),
      ),
    );

    if (result != null) {
      setState(() {
        _currentFilter = result;
      });
      _applyFilters();
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final cartService = CartService();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FC),
        body: Stack(
          children: [
            // Soft lavender ambient wash in top-right corner
            Positioned(
              top: -30,
              right: -50,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.primaryColor.withValues(alpha: 0.10),
                      AppTheme.primaryColor.withValues(alpha: 0.03),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── TOP BAR: Screen Name + Cart & Bell ──────────────────────
                Padding(
                  padding: EdgeInsets.fromLTRB(20, topPadding + 14, 20, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Browse Events',
                              style: GoogleFonts.poppins(
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textColor,
                                letterSpacing: -0.4,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Discover & book exciting events near you',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppTheme.subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Row(
                        children: [
                          ListenableBuilder(
                            listenable: cartService,
                            builder: (context, _) {
                              final count = cartService.itemCount;
                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  _CircleActionButton(
                                    icon: Icons.shopping_bag_outlined,
                                    onPressed: () =>
                                        context.push('/customer/cart'),
                                  ),
                                  if (count > 0)
                                    Positioned(
                                      right: -2,
                                      top: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: AppTheme.primaryColor,
                                          shape: BoxShape.circle,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        child: Text(
                                          '$count',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(width: 10),
                          _CircleActionButton(
                            icon: Icons.notifications_none_rounded,
                            onPressed: () =>
                                context.push('/customer/notifications'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── PILL SEARCH BAR ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF060B28).withValues(alpha: 0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => _applyFilters(),
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        color: AppTheme.textColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search events (e.g., Concert, Match, Show...)',
                        hintStyle: GoogleFonts.poppins(
                          fontSize: 13.5,
                          color: const Color(0xFF94A3B8),
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(left: 14, right: 8),
                          child: Icon(
                            Icons.search_rounded,
                            color: AppTheme.textColor,
                            size: 21,
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_searchController.text.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  _applyFilters();
                                },
                              )
                            else ...[
                              Container(
                                width: 1,
                                height: 22,
                                color: const Color(0xFFE2E8F0),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.tune_rounded,
                                  color: AppTheme.textColor,
                                  size: 20,
                                ),
                                onPressed: _openFilterBottomSheet,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ── CATEGORIES HEADER & ICON TILES ──────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Categories',
                        style: GoogleFonts.poppins(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor,
                          letterSpacing: -0.2,
                        ),
                      ),
                      GestureDetector(
                        onTap: _resetAllFilters,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              (_currentFilter.hasActiveFilters ||
                                      _selectedCategory != 'All')
                                  ? 'Reset'
                                  : 'See All',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: AppTheme.primaryColor,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  height: 86,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _categoriesList.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final cat = _categoriesList[index]['name'] as String;
                      final isAll = cat.toLowerCase() == 'all';
                      final isSelected =
                          _selectedCategory.toLowerCase() == cat.toLowerCase();
                      final icon = CategoryImageMapper.getCategoryIcon(cat);

                      return GestureDetector(
                        onTap: () {
                          if (!isSelected) {
                            setState(() {
                              _selectedCategory = cat;
                            });
                            _applyFilters();
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 78,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFEDE9FE)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryColor.withValues(alpha: 0.35)
                                  : const Color(0xFFE2E8F0)
                                      .withValues(alpha: 0.8),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                icon,
                                size: 24,
                                color: isSelected
                                    ? AppTheme.primaryColor
                                    : AppTheme.textColor,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isAll ? 'All Events' : cat,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  height: 1.15,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : AppTheme.textColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // ── UPCOMING EVENTS HEADER ──────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Upcoming Events',
                    style: GoogleFonts.poppins(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textColor,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // ── 2-COLUMN EVENTS GRID ────────────────────────────────────
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchEvents,
                    child: _isLoading
                        ? const LoadingView(message: 'Loading events...')
                        : _errorMessage != null
                            ? ErrorView(
                                message: _errorMessage!,
                                onRetry: _fetchEvents,
                              )
                            : _filteredEvents.isEmpty
                                ? EmptyState(
                                    title: 'No events found',
                                    message:
                                        'No events match the selected category or filters.',
                                    icon: Icons.filter_alt_off_rounded,
                                    action: ElevatedButton(
                                      onPressed: _resetAllFilters,
                                      child: const Text('Clear Filters'),
                                    ),
                                  )
                                : GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 2, 20, 24),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 14,
                                      mainAxisExtent: 282,
                                    ),
                                    itemCount: _filteredEvents.length,
                                    itemBuilder: (context, index) {
                                      final event = _filteredEvents[index];
                                      return _BrowseEventGridCard(
                                        event: event,
                                        onTap: () => context.push(
                                          '/customer/event-details/${event.id}',
                                          extra: event,
                                        ),
                                      );
                                    },
                                  ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _CircleActionButton({
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFE2E8F0).withValues(alpha: 0.9),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF060B28).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: AppTheme.textColor,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _BrowseEventGridCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;

  const _BrowseEventGridCard({
    required this.event,
    required this.onTap,
  });

  String _formatPrice(double price) {
    final numStr = price.toStringAsFixed(0);
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return '₹${numStr.replaceAllMapped(reg, (m) => '${m[1]},')}';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFE2E8F0).withValues(alpha: 0.75),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF060B28).withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 104,
                    width: double.infinity,
                    child: AppNetworkImage(
                      url: event.mainImage,
                      fit: BoxFit.cover,
                      errorWidget: Container(
                        color: const Color(0xFFEDE9FE),
                        child: const Icon(
                          Icons.event_rounded,
                          color: AppTheme.primaryColor,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                  if (event.category.isNotEmpty)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          event.category,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (event.formattedDate.isNotEmpty ||
                          event.formattedTime.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            children: [
                              if (event.formattedDate.isNotEmpty) ...[
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 11.5,
                                  color: AppTheme.subtitleColor,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    event.formattedDate,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 10.5,
                                      color: AppTheme.subtitleColor,
                                    ),
                                  ),
                                ),
                              ],
                              if (event.formattedDate.isNotEmpty &&
                                  event.formattedTime.isNotEmpty)
                                const SizedBox(width: 6),
                              if (event.formattedTime.isNotEmpty) ...[
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 11.5,
                                  color: AppTheme.subtitleColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  event.formattedTime,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    color: AppTheme.subtitleColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      if (event.location.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 12,
                                color: AppTheme.subtitleColor,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  event.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    color: AppTheme.subtitleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const Spacer(),
                      Text(
                        _formatPrice(event.price),
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 36,
                        child: ElevatedButton.icon(
                          onPressed: onTap,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          icon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                          ),
                          label: Text(
                            'Book Now',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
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
}
