import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/merchant_service.dart';
import '../../widgets/loading_view.dart';

class MerchantServiceDetailsScreen extends StatefulWidget {
  final String serviceId;
  final dynamic initialData;

  const MerchantServiceDetailsScreen({
    super.key,
    required this.serviceId,
    this.initialData,
  });

  @override
  State<MerchantServiceDetailsScreen> createState() =>
      _MerchantServiceDetailsScreenState();
}

class _MerchantServiceDetailsScreenState
    extends State<MerchantServiceDetailsScreen> {
  final _merchantService = MerchantService();
  late Map<String, dynamic> _service;
  bool _loading = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _service = (widget.initialData is Map<String, dynamic>)
        ? Map<String, dynamic>.from(widget.initialData as Map<String, dynamic>)
        : {};
    _fetchFreshDetails();
  }

  Future<void> _fetchFreshDetails() async {
    if (widget.serviceId.isEmpty) return;
    if (_service.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      final fresh = await _merchantService.getServiceDetails(widget.serviceId);
      if (fresh.isNotEmpty && mounted) {
        setState(() {
          _service = fresh;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error fetching service details: $e');
      }
    } finally {
      if (mounted && _loading) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openEdit() async {
    final updated = await context.push(
      '/merchant/edit-service/${widget.serviceId}',
      extra: _service,
    );
    if (updated == true) {
      _fetchFreshDetails();
    }
  }

  Future<void> _deleteService() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Service',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Text(
          'Are you sure you want to delete this service? This action cannot be undone.',
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: AppTheme.subtitleColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(
                color: AppTheme.subtitleColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Delete',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _deleting = true);
    try {
      await _merchantService.deleteService(widget.serviceId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Service deleted successfully',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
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

  String _extractImageUrl(Map<String, dynamic> service) {
    final raw = (service['image'] ??
            service['coverImage'] ??
            service['coverImageUrl'] ??
            service['imageUrl'] ??
            (service['images'] is List && (service['images'] as List).isNotEmpty
                ? service['images'][0]
                : null))
        ?.toString();
    return ApiConfig.resolveImageUrl(raw);
  }

  String _formatCurrency(double amount) {
    if (amount == 0) return '0';
    final numStr = amount.toStringAsFixed(0);
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return numStr.replaceAllMapped(reg, (Match m) => '${m[1]},');
  }

  String? _formatGuests(dynamic minG, dynamic maxG) {
    final minVal =
        (minG is num) ? minG.toInt() : int.tryParse(minG?.toString() ?? '');
    final maxVal =
        (maxG is num) ? maxG.toInt() : int.tryParse(maxG?.toString() ?? '');

    if (minVal != null && maxVal != null) {
      return '$minVal–$maxVal guests';
    } else if (maxVal != null) {
      return 'Up to $maxVal guests';
    } else if (minVal != null) {
      return 'Minimum $minVal guests';
    }
    return null;
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: AppTheme.tintVioletBg,
      child: const Center(
        child: Icon(
          Icons.storefront_rounded,
          size: 52,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_deleting || (_loading && _service.isEmpty)) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8F8FC),
        body: LoadingView(),
      );
    }

    final name = _service['name']?.toString() ?? 'Service Details';
    final category = (_service['category']?.toString() ?? 'General').trim();
    final numPrice = _service['price'] ?? _service['basePrice'];
    final price = (numPrice is num)
        ? numPrice.toDouble()
        : double.tryParse(numPrice?.toString() ?? '0') ?? 0.0;
    final desc = (_service['description']?.toString() ?? '').trim();
    final isActive = (_service['active'] ?? _service['isActive']) == true;
    final imageUrl = _extractImageUrl(_service);
    final addOns = _service['addOns'] as List? ?? [];
    final highlights = _service['highlights'] as List? ?? [];
    final guestText = _formatGuests(_service['minGuests'], _service['maxGuests']);
    final location = (_service['location']?.toString() ?? '').trim();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FC),
        body: SafeArea(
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
                        'Service Details',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor,
                        ),
                      ),
                    ),
                    _HeaderActionCircle(
                      icon: Icons.edit_outlined,
                      color: AppTheme.textColor,
                      onTap: _openEdit,
                    ),
                    const SizedBox(width: 8),
                    _HeaderActionCircle(
                      icon: Icons.delete_outline_rounded,
                      color: AppTheme.errorColor,
                      onTap: _deleteService,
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
                                          _buildImagePlaceholder(),
                                    )
                                  : _buildImagePlaceholder(),
                              Positioned(
                                top: 12,
                                left: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? const Color(0xFF16A34A)
                                        : const Color(0xFFF59E0B),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isActive ? '• Active' : '• Inactive',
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

                      const SizedBox(height: 16),

                      // Category Pill + Price
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1EEFA),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              category,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            price > 0 ? '₹${_formatCurrency(price)}' : 'Free',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Service Name
                      Text(
                        name,
                        style: GoogleFonts.poppins(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textColor,
                          letterSpacing: -0.4,
                          height: 1.2,
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Grouped Service Metadata Card
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFEEF2F6)),
                        ),
                        child: Column(
                          children: [
                            _InfoTile(
                              icon: Icons.local_offer_outlined,
                              label: 'Category',
                              value: category,
                            ),
                            const Divider(
                              height: 1,
                              color: Color(0xFFF1F5F9),
                            ),
                            _InfoTile(
                              icon: Icons.currency_rupee_rounded,
                              label: 'Base Price',
                              value: price > 0
                                  ? '₹${_formatCurrency(price)}'
                                  : 'Free',
                            ),
                            if (location.isNotEmpty) ...[
                              const Divider(
                                height: 1,
                                color: Color(0xFFF1F5F9),
                              ),
                              _InfoTile(
                                icon: Icons.location_on_outlined,
                                label: 'Location',
                                value: location,
                              ),
                            ],
                            if (guestText != null) ...[
                              const Divider(
                                height: 1,
                                color: Color(0xFFF1F5F9),
                              ),
                              _InfoTile(
                                icon: Icons.people_outline_rounded,
                                label: 'Guest Capacity',
                                value: guestText,
                              ),
                            ],
                            const Divider(
                              height: 1,
                              color: Color(0xFFF1F5F9),
                            ),
                            _InfoTile(
                              icon: isActive
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              label: 'Visibility',
                              value: isActive
                                  ? 'Active (Visible to customers)'
                                  : 'Inactive (Hidden from customers)',
                            ),
                          ],
                        ),
                      ),

                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFEEF2F6)),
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
                                desc,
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

                      if (highlights.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFEEF2F6)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Highlights',
                                style: GoogleFonts.poppins(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...highlights.map((h) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_outline_rounded,
                                          size: 16,
                                          color: AppTheme.primaryColor,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            h.toString(),
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              color: const Color(0xFF475569),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )),
                            ],
                          ),
                        ),
                      ],

                      if (addOns.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFEEF2F6)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add-ons',
                                style: GoogleFonts.poppins(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...addOns.map((a) {
                                final title = a is Map
                                    ? (a['name'] ?? a['title'] ?? 'Add-on')
                                        .toString()
                                    : a.toString();
                                final addOnPrice = a is Map
                                    ? ((a['price'] as num?)?.toDouble() ?? 0.0)
                                    : 0.0;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            color: AppTheme.textColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      if (addOnPrice > 0)
                                        Text(
                                          '+₹${_formatCurrency(addOnPrice)}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }),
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
                            onPressed: _openEdit,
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
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: Text(
                              'Edit Service',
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
                            onPressed: _deleteService,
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
