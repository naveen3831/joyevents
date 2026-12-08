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

class MerchantServicesScreen extends StatefulWidget {
  const MerchantServicesScreen({super.key});

  @override
  State<MerchantServicesScreen> createState() => _MerchantServicesScreenState();
}

class _MerchantServicesScreenState extends State<MerchantServicesScreen> {
  final _merchantService = MerchantService();
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  String? _error;
  List<dynamic> _services = [];
  String _searchQuery = '';
  String _statusFilter = 'All'; // 'All' | 'Active' | 'Inactive' | 'Deleted'
  String _sortBy = 'Recent'; // 'Recent' | 'Price: Low' | 'Price: High'

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _merchantService.getMyServices(),
        AuthService().getMe(),
      ]);
      if (mounted) {
        setState(() => _services = results[0] as List);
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

  bool _isDeleted(Map<dynamic, dynamic> map) {
    return map['isDeleted'] == true ||
        map['deleted'] == true ||
        map['status']?.toString().toLowerCase() == 'deleted';
  }

  bool _isActive(Map<dynamic, dynamic> map) {
    if (_isDeleted(map)) return false;
    return map['active'] == true || map['isActive'] == true;
  }

  double _servicePrice(Map<dynamic, dynamic> map) {
    final numPrice = map['price'] ?? map['basePrice'];
    return (numPrice is num)
        ? numPrice.toDouble()
        : double.tryParse(numPrice?.toString() ?? '0') ?? 0.0;
  }

  List<dynamic> get _filteredServices {
    final list = _services.where((svc) {
      final map = svc is Map ? svc : <String, dynamic>{};
      final name = map['name']?.toString().toLowerCase() ?? '';
      final category = map['category']?.toString().toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();

      final matchesQuery =
          query.isEmpty || name.contains(query) || category.contains(query);

      bool matchesStatus = true;
      if (_statusFilter == 'Active') {
        matchesStatus = _isActive(map);
      } else if (_statusFilter == 'Inactive') {
        matchesStatus = !_isActive(map) && !_isDeleted(map);
      } else if (_statusFilter == 'Deleted') {
        matchesStatus = _isDeleted(map);
      }

      return matchesQuery && matchesStatus;
    }).toList();

    if (_sortBy == 'Price: Low') {
      list.sort((a, b) => _servicePrice(a as Map).compareTo(_servicePrice(b as Map)));
    } else if (_sortBy == 'Price: High') {
      list.sort((a, b) => _servicePrice(b as Map).compareTo(_servicePrice(a as Map)));
    }

    return list;
  }

  int _countForStatus(String filterName) {
    if (filterName == 'All') return _services.length;
    return _services.where((svc) {
      final map = svc is Map ? svc : <String, dynamic>{};
      if (filterName == 'Active') return _isActive(map);
      if (filterName == 'Inactive') return !_isActive(map) && !_isDeleted(map);
      if (filterName == 'Deleted') return _isDeleted(map);
      return true;
    }).length;
  }

  Future<void> _confirmDeleteService(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Service?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Text(
          'Are you sure you want to delete "$name"? This action cannot be undone.',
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
        await _merchantService.deleteService(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Service deleted'),
              backgroundColor: AppTheme.primaryColor,
            ),
          );
          _loadServices();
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
    const options = ['Recent', 'Price: Low', 'Price: High'];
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
                'Sort Services',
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
    final filtered = _filteredServices;
    final totalCount = _countForStatus('All');
    final activeCount = _countForStatus('Active');
    final inactiveCount = _countForStatus('Inactive');
    final deletedCount = _countForStatus('Deleted');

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

              // 2. Title + Add Service Button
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
                            'Services',
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textColor,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Create, update and manage your services',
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
                        await context.push('/merchant/create-service');
                        _loadServices();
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
                        'Add Service',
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
                        icon: Icons.layers_outlined,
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
                        icon: Icons.check_circle_outline_rounded,
                        iconColor: const Color(0xFF10B981),
                        count: '$activeCount',
                        label: 'Active',
                        onTap: () => setState(() => _statusFilter = 'Active'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStatCard(
                        bgColor: const Color(0xFFFEF0F2),
                        icon: Icons.pause_circle_outline_rounded,
                        iconColor: const Color(0xFFEF4444),
                        count: '$inactiveCount',
                        label: 'Inactive',
                        onTap: () => setState(() => _statusFilter = 'Inactive'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStatCard(
                        bgColor: const Color(0xFFFEF0F2),
                        icon: Icons.delete_outline_rounded,
                        iconColor: const Color(0xFFEF4444),
                        count: '$deletedCount',
                        label: 'Deleted',
                        onTap: () => setState(() => _statusFilter = 'Deleted'),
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
                          hintText: 'Search services...',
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
                    _buildFilterChip('Active'),
                    const SizedBox(width: 7),
                    _buildFilterChip('Inactive'),
                    const SizedBox(width: 7),
                    _buildFilterChip('Deleted'),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 6. Services List
              Expanded(
                child: _loading
                    ? const LoadingView()
                    : _error != null
                        ? _buildError()
                        : _services.isEmpty
                            ? const EmptyState(
                                icon: Icons.storefront_outlined,
                                title: 'No Services Yet',
                                message:
                                    'Add your first service to start receiving bookings.',
                              )
                            : filtered.isEmpty
                                ? _buildNoResultsView()
                                : RefreshIndicator(
                                    onRefresh: _loadServices,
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
                                        final svcMap = filtered[i] is Map
                                            ? Map<String, dynamic>.from(
                                                filtered[i] as Map)
                                            : <String, dynamic>{};
                                        final id = svcMap['_id']?.toString() ??
                                            svcMap['id']?.toString() ??
                                            '';
                                        final name =
                                            svcMap['name']?.toString() ??
                                                'Service';
                                        return _ServiceCard(
                                          service: svcMap,
                                          isActive: _isActive(svcMap),
                                          isDeleted: _isDeleted(svcMap),
                                          onView: () async {
                                            await context.push(
                                              '/merchant/service-details/$id',
                                              extra: svcMap,
                                            );
                                            _loadServices();
                                          },
                                          onEdit: () async {
                                            await context.push(
                                              '/merchant/edit-service/$id',
                                              extra: svcMap,
                                            );
                                            _loadServices();
                                          },
                                          onDelete: () =>
                                              _confirmDeleteService(id, name),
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
              'No Matching Services',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'No services matched your search or status filter criteria.',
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
            _error ?? 'Failed to load services',
            style: GoogleFonts.poppins(
              color: AppTheme.subtitleColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadServices,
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

class _ServiceCard extends StatelessWidget {
  final Map<String, dynamic> service;
  final bool isActive;
  final bool isDeleted;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ServiceCard({
    required this.service,
    required this.isActive,
    required this.isDeleted,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final name = service['name']?.toString() ?? 'Service';
    final category = service['category']?.toString().trim() ?? 'General';
    final numPrice = service['price'] ?? service['basePrice'];
    final price = (numPrice is num)
        ? numPrice.toDouble()
        : double.tryParse(numPrice?.toString() ?? '0') ?? 0.0;

    final rawImage = (service['image'] ??
            service['coverImage'] ??
            service['coverImageUrl'] ??
            service['imageUrl'] ??
            (service['images'] is List && (service['images'] as List).isNotEmpty
                ? service['images'][0]
                : null))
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
          onTap: onView,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 88,
                    height: 72,
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _buildPlaceholderImage(),
                          )
                        : _buildPlaceholderImage(),
                  ),
                ),

                const SizedBox(width: 11),

                // Middle Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatusPill(),
                      const SizedBox(height: 4),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.local_offer_outlined,
                            size: 12,
                            color: AppTheme.subtitleColor,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppTheme.subtitleColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        price > 0 ? formatINR(price) : 'Free',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // Right Inline Action Icons (Edit, View, Delete)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _InlineActionIcon(
                      icon: Icons.edit_outlined,
                      color: AppTheme.subtitleColor,
                      onTap: onEdit,
                    ),
                    _InlineActionIcon(
                      icon: Icons.visibility_outlined,
                      color: AppTheme.subtitleColor,
                      onTap: onView,
                    ),
                    _InlineActionIcon(
                      icon: Icons.delete_outline_rounded,
                      color: AppTheme.errorColor,
                      onTap: onDelete,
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

  Widget _buildStatusPill() {
    final Color bgColor;
    final Color textColor;
    final String label;

    if (isDeleted) {
      bgColor = const Color(0xFFFEE2E2);
      textColor = const Color(0xFFDC2626);
      label = 'Deleted';
    } else if (isActive) {
      bgColor = const Color(0xFFDCFCE7);
      textColor = const Color(0xFF16A34A);
      label = '• Active';
    } else {
      bgColor = const Color(0xFFFEF3C7);
      textColor = const Color(0xFFD97706);
      label = '• Inactive';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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

  Widget _buildPlaceholderImage() {
    return Container(
      color: AppTheme.tintVioletBg,
      child: const Center(
        child: Icon(
          Icons.storefront_rounded,
          size: 28,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }
}

class _InlineActionIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _InlineActionIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}
