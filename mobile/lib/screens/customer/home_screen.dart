import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_theme.dart';
import '../../models/event_model.dart';
import '../../models/service_model.dart';
import '../../services/auth_service.dart';
import '../../services/cart_service.dart';
import '../../services/event_service.dart';
import '../../services/merchant_service.dart';
import '../../services/service_service.dart';
import '../../utils/category_image_mapper.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/service_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final EventService _eventService = EventService();
  final ServiceService _serviceService = ServiceService();
  final _searchController = TextEditingController();
  final PageController _bannerController = PageController();

  List<EventModel> _events = [];
  List<ServiceModel> _services = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedCategory = 'All';
  int _bannerIndex = 0;

  List<Map<String, dynamic>> _categories = [
    {'name': 'All', 'icon': Icons.calendar_today_outlined},
    {'name': 'Music', 'icon': Icons.music_note_rounded},
    {'name': 'Wedding', 'icon': Icons.favorite_outline_rounded},
    {'name': 'Corporate', 'icon': Icons.business_center_outlined},
    {'name': 'Birthday', 'icon': Icons.cake_outlined},
    {'name': 'Catering', 'icon': Icons.restaurant_outlined},
    {'name': 'Photography', 'icon': Icons.camera_alt_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _loadHomeData();
  }

  Future<void> _fetchCategories() async {
    try {
      final rawCats = await MerchantService().getCategories();
      if (rawCats.isNotEmpty && mounted) {
        final List<Map<String, dynamic>> loaded = [
          {'name': 'All', 'icon': Icons.calendar_today_outlined}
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
          _categories = loaded;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    _bannerController.dispose();
    super.dispose();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final eventsFuture = _eventService.getEvents(
        category: _selectedCategory,
        search: _searchController.text,
      );
      final servicesFuture = _serviceService.getServices(
        category: _selectedCategory,
        search: _searchController.text,
      );

      final results = await Future.wait([eventsFuture, servicesFuture]);

      if (mounted) {
        setState(() {
          _events = results[0] as List<EventModel>;
          _services = results[1] as List<ServiceModel>;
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

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final userName = user?.name ?? 'Guest';
    final cartService = CartService();
    final topPadding = MediaQuery.of(context).padding.top;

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

            RefreshIndicator(
              onRefresh: _loadHomeData,
              edgeOffset: topPadding + 60,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── TOP BAR: Logo + Notification & Cart ──────────────────
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  'assets/images/eventoza_logo.png',
                                  width: 38,
                                  height: 38,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'EVENTOZA',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textColor,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  _CircleActionButton(
                                    icon: Icons.notifications_none_rounded,
                                    onPressed: () =>
                                        context.push('/customer/notifications'),
                                  ),
                                  Positioned(
                                    right: 9,
                                    top: 9,
                                    child: Container(
                                      width: 7,
                                      height: 7,
                                      decoration: const BoxDecoration(
                                        color: AppTheme.primaryColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 10),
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
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // ── GREETING ─────────────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello,',
                            style: GoogleFonts.poppins(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.subtitleColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$userName 👋',
                            style: GoogleFonts.poppins(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textColor,
                              letterSpacing: -0.4,
                              height: 1.15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Discover amazing events and trusted services near you.',
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              color: AppTheme.subtitleColor,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // ── PILL SEARCH BAR ──────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF060B28)
                                  .withValues(alpha: 0.06),
                              blurRadius: 18,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          onSubmitted: (_) => _loadHomeData(),
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            color: AppTheme.textColor,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search events, services, venues...',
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
                                color: AppTheme.subtitleColor,
                                size: 22,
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
                                      _loadHomeData();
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
                                    onPressed: () =>
                                        context.push('/customer/events'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // ── HERO BANNER CAROUSEL ─────────────────────────────────
                    SizedBox(
                      height: 174,
                      child: Stack(
                        children: [
                          PageView(
                            controller: _bannerController,
                            onPageChanged: (idx) {
                              setState(() => _bannerIndex = idx);
                            },
                            children: [
                              _HeroBannerSlide(
                                title: 'Find & Book\nAmazing Events',
                                subtitle: 'Sports  •  Music  •  Entertainment',
                                ctaLabel: 'Explore Events',
                                imageAsset: 'assets/images/categories/music.jpg',
                                onTap: () => context.push('/customer/events'),
                              ),
                              _HeroBannerSlide(
                                title: 'Book Trusted\nEvent Services',
                                subtitle: 'Venues  •  Catering  •  Photography',
                                ctaLabel: 'Explore Services',
                                imageAsset:
                                    'assets/images/categories/wedding.jpg',
                                onTap: () => context.push('/customer/services'),
                              ),
                              _HeroBannerSlide(
                                title: 'Plan Memorable\nCelebrations',
                                subtitle: 'Birthdays  •  Weddings  •  Corporate',
                                ctaLabel: 'Browse All',
                                imageAsset:
                                    'assets/images/categories/corporate.jpg',
                                onTap: () => context.push('/customer/events'),
                              ),
                            ],
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 10,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(3, (index) {
                                final active = index == _bannerIndex;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  width: active ? 8 : 6,
                                  height: active ? 8 : 6,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.45),
                                    shape: BoxShape.circle,
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ── CATEGORIES ───────────────────────────────────────────
                    _SectionHeader(
                      title: 'Categories',
                      onSeeAll: () => context.push('/customer/events'),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 82,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _categories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final catItem = _categories[index];
                          final catName = catItem['name'] as String;
                          final isSelected = _selectedCategory.toLowerCase() ==
                              catName.toLowerCase();
                          final icon =
                              CategoryImageMapper.getCategoryIcon(catName);

                          return GestureDetector(
                            onTap: () {
                              if (!isSelected) {
                                setState(() {
                                  _selectedCategory = catName;
                                });
                                _loadHomeData();
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 74,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFEDE9FE)
                                    : const Color(0xFFF1EEFA),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : Colors.transparent,
                                  width: 1.5,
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
                                        : const Color(0xFF312E81),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    catName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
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

                    const SizedBox(height: 24),

                    // ── CONTENT: Upcoming Events & Popular Services ───────────
                    if (_isLoading)
                      const SizedBox(
                        height: 200,
                        child: LoadingView(
                            message: 'Loading events & services...'),
                      )
                    else if (_errorMessage != null)
                      ErrorView(
                        message: _errorMessage!,
                        onRetry: _loadHomeData,
                      )
                    else ...[
                      // Upcoming Events
                      _SectionHeader(
                        title: 'Upcoming Events',
                        onSeeAll: () => context.push('/customer/events'),
                      ),
                      const SizedBox(height: 12),

                      if (_events.isEmpty)
                        const EmptyState(
                          title: 'No Events Found',
                          message: 'No events matching your selected criteria.',
                          icon: Icons.event_busy_outlined,
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: _events.length > 5 ? 5 : _events.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final event = _events[index];
                            return _HomeEventRowCard(
                              event: event,
                              onTap: () => context.push(
                                '/customer/event-details/${event.id}',
                                extra: event,
                              ),
                            );
                          },
                        ),

                      const SizedBox(height: 26),

                      // Popular Services
                      _SectionHeader(
                        title: 'Popular Services',
                        onSeeAll: () => context.push('/customer/services'),
                      ),
                      const SizedBox(height: 12),

                      if (_services.isEmpty)
                        const EmptyState(
                          title: 'No Services Found',
                          message: 'No services available at the moment.',
                          icon: Icons.miscellaneous_services_outlined,
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisExtent: 210,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount:
                              _services.length > 4 ? 4 : _services.length,
                          itemBuilder: (context, index) {
                            final service = _services[index];
                            return ServiceCard(
                              service: service,
                              onTap: () => context.push(
                                '/customer/service-details/${service.id}',
                                extra: service,
                              ),
                            );
                          },
                        ),
                    ],

                    const SizedBox(height: 32),
                  ],
                ),
              ),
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

class _HeroBannerSlide extends StatelessWidget {
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String imageAsset;
  final VoidCallback onTap;

  const _HeroBannerSlide({
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.imageAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFF4C1D95),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF311068).withValues(alpha: 0.92),
                    const Color(0xFF5B21B6).withValues(alpha: 0.78),
                    const Color(0xFF7C3AED).withValues(alpha: 0.55),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(99),
                    child: InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(99),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ctaLabel,
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textColor,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: AppTheme.textColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAll;

  const _SectionHeader({
    required this.title,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textColor,
              letterSpacing: -0.2,
            ),
          ),
          GestureDetector(
            onTap: onSeeAll,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'See All',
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
    );
  }
}

/// Horizontal event card matching the reference screenshot.
class _HomeEventRowCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;

  const _HomeEventRowCard({
    required this.event,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF060B28).withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 116,
                  height: 116,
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
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (event.category.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          event.category,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textColor,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (event.formattedDate.isNotEmpty)
                      _MetaRow(
                        icon: Icons.calendar_today_outlined,
                        text: event.formattedDate,
                      ),
                    if (event.formattedTime.isNotEmpty)
                      _MetaRow(
                        icon: Icons.access_time_rounded,
                        text: event.formattedTime,
                      ),
                    if (event.location.isNotEmpty)
                      _MetaRow(
                        icon: Icons.location_on_outlined,
                        text: event.location,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppTheme.primaryColor,
                  size: 17,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaRow({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Icon(
            icon,
            size: 13,
            color: AppTheme.subtitleColor,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              text,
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
    );
  }
}
