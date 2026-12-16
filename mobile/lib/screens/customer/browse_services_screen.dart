import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_theme.dart';
import 'custom_service_request_screen.dart';
import '../../models/cart_model.dart';
import '../../models/service_model.dart';
import '../../services/cart_service.dart';
import '../../services/merchant_service.dart';
import '../../services/service_service.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

/// Browse Services screen matching the clean lavender-white card grid layout.
class BrowseServicesScreen extends StatefulWidget {
  const BrowseServicesScreen({super.key});

  @override
  State<BrowseServicesScreen> createState() => _BrowseServicesScreenState();
}

class _BrowseServicesScreenState extends State<BrowseServicesScreen> {
  final ServiceService _serviceService = ServiceService();
  final TextEditingController _searchController = TextEditingController();

  List<ServiceModel> _allServices = [];
  List<ServiceModel> _displayedServices = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedCategory = 'All';

  List<Map<String, dynamic>> _categoriesList = [
    {'name': 'All'},
    {'name': 'Catering'},
    {'name': 'Engagement'},
    {'name': 'Decoration'},
    {'name': 'Photography'},
    {'name': 'Wedding Services'},
    {'name': 'Music'},
    {'name': 'DJ'},
    {'name': 'Venue'},
    {'name': 'Makeup'},
    {'name': 'Transport'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchServices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      final rawCats = await MerchantService().getCategories(type: 'service');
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

  Future<void> _fetchServices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _serviceService.getServices(
        category: 'All',
        search: '',
      );
      if (mounted) {
        setState(() {
          _allServices = list;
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
    final query = _searchController.text.trim().toLowerCase();
    final selected = _selectedCategory.trim().toLowerCase();

    _displayedServices = _allServices.where((s) {
      final matchesCategory = selected == 'all' ||
          selected == 'all services' ||
          s.category.trim().toLowerCase() == selected ||
          s.category.trim().toLowerCase().contains(selected) ||
          selected.contains(s.category.trim().toLowerCase());

      if (!matchesCategory) return false;
      if (query.isEmpty) return true;

      return s.name.toLowerCase().contains(query) ||
          s.category.toLowerCase().contains(query) ||
          s.location.toLowerCase().contains(query);
    }).toList();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _selectedCategory = 'All';
      _applyFilters();
    });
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
                              'Browse Services',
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
                              'Discover & book top event services',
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
                      onChanged: (_) => setState(_applyFilters),
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        color: AppTheme.textColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search services (e.g., Catering, Decor...)',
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
                                  setState(_applyFilters);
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
                                onPressed: _resetFilters,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ── CUSTOM REQUEST BUTTON (RIGHT ALIGNED BELOW SEARCH) ────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CustomServiceRequestScreen(),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppTheme.primaryColor,
                              Color(0xFFEC4899),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryColor
                                  .withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Custom Request',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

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
                        onTap: _resetFilters,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _selectedCategory.toLowerCase() != 'all'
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
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _categoriesList.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = _categoriesList[index]['name'] as String;
                      final isAll = cat.toLowerCase() == 'all';
                      final isSelected =
                          _selectedCategory.toLowerCase() == cat.toLowerCase();

                      return GestureDetector(
                        onTap: () {
                          if (!isSelected) {
                            setState(() {
                              _selectedCategory = cat;
                              _applyFilters();
                            });
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    colors: [
                                      AppTheme.primaryColor,
                                      Color(0xFFEC4899),
                                    ],
                                  )
                                : null,
                            color: isSelected ? null : Colors.white,
                            borderRadius: BorderRadius.circular(99),
                            border: isSelected
                                ? null
                                : Border.all(
                                    color: const Color(0xFFE2E8F0),
                                    width: 1,
                                  ),
                          ),
                          child: Center(
                            child: Text(
                              isAll ? 'All' : cat,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.textColor,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // ── POPULAR SERVICES HEADER ─────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Popular Services',
                    style: GoogleFonts.poppins(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textColor,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // ── 2-COLUMN SERVICES GRID ──────────────────────────────────
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchServices,
                    child: _isLoading
                        ? const LoadingView(message: 'Loading services...')
                        : _errorMessage != null
                            ? ErrorView(
                                message: _errorMessage!,
                                onRetry: _fetchServices,
                              )
                            : _displayedServices.isEmpty
                                ? EmptyState(
                                    title: 'No Services Found',
                                    message:
                                        'No event services match your selected category.',
                                    icon: Icons.miscellaneous_services_outlined,
                                    action: ElevatedButton(
                                      onPressed: _resetFilters,
                                      child: const Text('Show All Services'),
                                    ),
                                  )
                                : ListView.separated(
                                    physics: const BouncingScrollPhysics(
                                      parent: AlwaysScrollableScrollPhysics(),
                                    ),
                                    cacheExtent: 600,
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 2, 20, 24),
                                    itemCount: _displayedServices.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 16),
                                    itemBuilder: (context, index) {
                                      final service = _displayedServices[index];
                                      return SizedBox(
                                        height: 250,
                                        child: _BrowseServiceGridCard(
                                          service: service,
                                          onTap: () => context.push(
                                            '/customer/service-details/${service.id}',
                                            extra: service,
                                          ),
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

class _BrowseServiceGridCard extends StatelessWidget {
  final ServiceModel service;
  final VoidCallback onTap;

  const _BrowseServiceGridCard({
    required this.service,
    required this.onTap,
  });

  String _formatPrice(double price) {
    final numStr = price.toStringAsFixed(0);
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return 'From ₹${numStr.replaceAllMapped(reg, (m) => '${m[1]},')}';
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
              SizedBox(
                height: 112,
                width: double.infinity,
                child: AppNetworkImage(
                  url: service.mainImage,
                  fit: BoxFit.cover,
                  errorWidget: Container(
                    color: const Color(0xFFEDE9FE),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppTheme.primaryColor,
                      size: 32,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatPrice(service.price),
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        height: 36,
                        child: Row(
                          children: [
                            Expanded(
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
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () {
                                CartService().addItem(
                                  CartItem(
                                    id: service.id,
                                    type: 'service',
                                    title: service.name,
                                    price: service.price,
                                    date: '',
                                    time: '',
                                    image: service.images.isNotEmpty
                                        ? service.images.first
                                        : '',
                                  ),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('${service.name} added to cart'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryColor,
                                side: const BorderSide(
                                  color: AppTheme.primaryColor,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              icon: const Icon(
                                Icons.add_shopping_cart_rounded,
                                size: 15,
                              ),
                              label: Text(
                                'Cart',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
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
        ),
      ),
    );
  }

}
