import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/cart_model.dart';
import '../../models/service_model.dart';
import '../../services/auth_service.dart';
import '../../services/cart_service.dart';
import '../../services/message_service.dart';
import '../../services/service_service.dart';
import '../../utils/category_image_mapper.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/contact_bottom_sheet.dart';

class ServiceDetailsScreen extends StatefulWidget {
  final String serviceId;
  final Object? serviceModel;

  const ServiceDetailsScreen({
    super.key,
    required this.serviceId,
    this.serviceModel,
  });

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  static const Color _bgColor = Color(0xFFF8F8FC);
  static const Color _primary = Color(0xFF5B21B6);
  static const Color _lavender = Color(0xFFF1EEFA);
  static const Color _ink = Color(0xFF0D1B2E);
  static const Color _muted = Color(0xFF64748B);

  final ServiceService _serviceService = ServiceService();
  final MessageService _messageService = MessageService();
  final PageController _pageController = PageController();

  ServiceModel? _service;
  bool _isLoading = true;
  bool _isFavorited = false;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (widget.serviceModel is ServiceModel) {
      if (mounted) {
        setState(() {
          _service = widget.serviceModel as ServiceModel;
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final list = await _serviceService.getServices();
      final match = list.where((s) => s.id == widget.serviceId).toList();
      if (mounted) {
        setState(() {
          _service = match.isNotEmpty ? match.first : null;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<String> _galleryImages() {
    if (_service == null) return [];
    final imgs = _service!.images
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (imgs.isNotEmpty) return imgs;
    if (_service!.mainImage.trim().isNotEmpty) {
      return [_service!.mainImage.trim()];
    }
    return [];
  }

  void _addToCart() {
    if (_service == null) return;
    final cartItem = CartItem(
      id: _service!.id,
      title: _service!.name,
      type: 'service',
      serviceId: _service!.id,
      price: _service!.price,
      image: _service!.mainImage,
      date: DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      time: '10:00 AM',
    );
    CartService().addItem(cartItem);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_service!.name} added to cart!'),
        backgroundColor: _primary,
        action: SnackBarAction(
          label: 'View Cart',
          textColor: Colors.white,
          onPressed: () {
            if (mounted) context.push('/customer/cart');
          },
        ),
      ),
    );
  }

  void _bookNow() {
    if (_service == null) return;
    final checkoutPayload = {
      'type': 'service',
      'id': _service!.id,
      'title': _service!.name,
      'price': _service!.price,
      'unitPrice': _service!.price,
      'date': DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      'time': '10:00 AM',
      'location': _service!.location,
      'quantity': 1,
      'image': _service!.mainImage,
    };
    context.push('/customer/checkout', extra: checkoutPayload);
  }

  void _showEnquiryDialog() {
    if (_service == null) return;

    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    if (user == null) {
      context.push('/login');
      return;
    }

    final providerName = (_service!.createdByName ?? '').trim().isNotEmpty
        ? _service!.createdByName!.trim()
        : 'Service Provider';

    ContactBottomSheet.show(
      context: context,
      title: 'Enquire About Service',
      personName: providerName,
      description: 'Send an enquiry to $providerName regarding ${_service!.name}.',
      hintText: 'Ask about availability, custom packages, or pricing...',
      onSend: (messageText) async {
        await _messageService.sendEnquiry(
          senderName: user.name,
          senderEmail: user.email,
          message: messageText,
          merchantId: _service!.createdById,
          serviceId: _service!.id,
          customerId: user.id,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Enquiry sent to provider!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      },
    );
  }

  void _openShareSheet() {
    if (_service == null) return;
    final s = _service!;
    final serviceUrl = 'https://joyevents.speshway.site/services/${s.id}';
    final fullDetails =
        '${s.name} (${s.category})\nStarting at ₹${s.price.toStringAsFixed(0)}\n$serviceUrl';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
              const Text(
                'Share Service',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: _muted),
              ),
              const SizedBox(height: 16),
              _ShareOptionTile(
                icon: Icons.link_rounded,
                title: 'Copy Service Link',
                subtitle: serviceUrl,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: serviceUrl));
                  Navigator.pop(sheetCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Service link copied to clipboard!'),
                      backgroundColor: _primary,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _ShareOptionTile(
                icon: Icons.content_copy_rounded,
                title: 'Copy Full Service Details',
                subtitle: 'Title, category, starting price & link',
                onTap: () {
                  Clipboard.setData(ClipboardData(text: fullDetails));
                  Navigator.pop(sheetCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Service details copied to clipboard!'),
                      backgroundColor: _primary,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _ShareOptionTile(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Send Enquiry to Provider',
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

  void _openFullscreenImage(List<String> images, int initialIndex) {
    if (images.isEmpty) return;
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            PageView.builder(
              controller: PageController(initialPage: initialIndex),
              itemCount: images.length,
              itemBuilder: (_, idx) => InteractiveViewer(
                child: Center(
                  child: AppNetworkImage(
                    url: images[idx],
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: SafeArea(
                child: IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                  ),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _leadSummary(ServiceModel s) {
    final desc = s.description.trim();
    if (desc.isEmpty) {
      return 'Plan and execute a memorable ${s.category.toLowerCase()} experience with our end-to-end support.';
    }
    final firstPeriod = desc.indexOf('.');
    if (firstPeriod > 20 && firstPeriod < 130) {
      return desc.substring(0, firstPeriod + 1);
    }
    if (desc.length > 110) {
      return '${desc.substring(0, 107).trimRight()}...';
    }
    return desc;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _bgColor,
        body: Center(
          child: CircularProgressIndicator(color: _primary),
        ),
      );
    }

    if (_service == null) {
      return Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _bgColor,
          elevation: 0,
          foregroundColor: _ink,
          title: const Text(
            'Service Details',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: const Center(
          child: Text(
            'Service not found',
            style: TextStyle(fontSize: 16, color: _muted),
          ),
        ),
      );
    }

    final s = _service!;
    final gallery = _galleryImages();
    final rawProvider = (s.createdByName ?? '').trim();
    final providerName = rawProvider.isNotEmpty ? rawProvider : 'Provider';
    final providerInitial = providerName[0].toUpperCase();
    final categoryLabel =
        s.category.trim().isNotEmpty ? s.category.trim() : 'Event Service';
    final categoryIcon = CategoryImageMapper.getCategoryIcon(categoryLabel);

    final inclusions = <_IncludedItem>[
      _IncludedItem(icon: categoryIcon, label: 'Decoration\nSetup'),
      const _IncludedItem(
        icon: Icons.restaurant_menu_rounded,
        label: 'Food &\nCatering',
      ),
      const _IncludedItem(
        icon: Icons.camera_alt_outlined,
        label: 'Photography\n& Video',
      ),
      const _IncludedItem(
        icon: Icons.people_outline_rounded,
        label: 'Guest\nManagement',
      ),
      const _IncludedItem(
        icon: Icons.card_giftcard_rounded,
        label: 'Customized\nAdd-ons',
      ),
      const _IncludedItem(
        icon: Icons.verified_user_outlined,
        label: 'On-time\nExecution',
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _bgColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: _ink,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: Text(
                        'Service Details',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    _TopActionIcon(
                      icon: _isFavorited
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      iconColor: _isFavorited ? const Color(0xFFE11D48) : _ink,
                      onTap: () {
                        setState(() => _isFavorited = !_isFavorited);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _isFavorited
                                  ? 'Saved to favorites'
                                  : 'Removed from favorites',
                            ),
                            backgroundColor: _primary,
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _TopActionIcon(
                      icon: Icons.ios_share_rounded,
                      iconColor: _ink,
                      onTap: _openShareSheet,
                    ),
                  ],
                ),
              ),

              // Scrollable Body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Image Carousel
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: SizedBox(
                          height: 210,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (gallery.isEmpty)
                                Container(
                                  color: _lavender,
                                  child: Icon(
                                    categoryIcon,
                                    size: 56,
                                    color: _primary,
                                  ),
                                )
                              else
                                PageView.builder(
                                  controller: _pageController,
                                  itemCount: gallery.length,
                                  onPageChanged: (index) {
                                    setState(() => _currentImageIndex = index);
                                  },
                                  itemBuilder: (_, idx) => AppNetworkImage(
                                    url: gallery[idx],
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height: 54,
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withValues(alpha: 0.45),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 12,
                                left: 0,
                                right: 0,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                    gallery.length > 1 ? gallery.length : 3,
                                    (index) {
                                      final active = gallery.length > 1
                                          ? index == _currentImageIndex
                                          : index == 0;
                                      return AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 3.5,
                                        ),
                                        width: active ? 8 : 7,
                                        height: active ? 8 : 7,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: active
                                              ? Colors.white
                                              : Colors.white
                                                  .withValues(alpha: 0.45),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              if (gallery.isNotEmpty)
                                Positioned(
                                  right: 10,
                                  bottom: 8,
                                  child: Material(
                                    color: Colors.black.withValues(alpha: 0.32),
                                    borderRadius: BorderRadius.circular(10),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => _openFullscreenImage(
                                        gallery,
                                        _currentImageIndex,
                                      ),
                                      child: const Padding(
                                        padding: EdgeInsets.all(6),
                                        child: Icon(
                                          Icons.fullscreen_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Category Pill + Starting Price
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _lavender,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(categoryIcon, size: 15, color: _primary),
                                const SizedBox(width: 6),
                                Text(
                                  categoryLabel,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: _primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'From ₹${s.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _primary,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Service Title
                      Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                          letterSpacing: -0.5,
                          height: 1.2,
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Lead Summary
                      Text(
                        _leadSummary(s),
                        style: const TextStyle(
                          fontSize: 14,
                          color: _muted,
                          height: 1.45,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Provider Card
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFEEF2F6)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: const BoxDecoration(
                                color: _lavender,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                providerInitial,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: _primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Provider',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _muted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    providerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: _ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: _showEnquiryDialog,
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 16,
                                color: _primary,
                              ),
                              label: const Text(
                                'Enquire',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: _primary,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: _primary,
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      // What's Included Section
                      const Text(
                        "What's Included",
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFEEF2F6)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _IncludedTile(item: inclusions[0]),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _IncludedTile(item: inclusions[1]),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _IncludedTile(item: inclusions[2]),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _IncludedTile(item: inclusions[3]),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _IncludedTile(item: inclusions[4]),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _IncludedTile(item: inclusions[5]),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Service Description Section
                      const Text(
                        'Service Description',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.description.trim().isNotEmpty
                            ? s.description.trim()
                            : 'Plan and execute your occasion with confidence using professional $categoryLabel support tailored to your schedule, venue requirements, and guest expectations.',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF475569),
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Sticky Bottom Action Bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: const Border(
                    top: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed: _addToCart,
                            icon: const Icon(
                              Icons.add_shopping_cart_rounded,
                              size: 19,
                              color: _primary,
                            ),
                            label: const Text(
                              'Add to Cart',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _primary,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: _primary,
                                width: 1.4,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _bookNow,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Book Now',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward_rounded, size: 19),
                              ],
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

class _TopActionIcon extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _TopActionIcon({
    required this.icon,
    required this.iconColor,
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
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }
}

class _IncludedItem {
  final IconData icon;
  final String label;

  const _IncludedItem({required this.icon, required this.label});
}

class _IncludedTile extends StatelessWidget {
  final _IncludedItem item;

  const _IncludedTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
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
          child: Icon(
            item.icon,
            size: 18,
            color: const Color(0xFF5B21B6),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            item.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Color(0xFF334155),
              height: 1.25,
            ),
          ),
        ),
      ],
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
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EEFA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: const Color(0xFF5B21B6)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0D1B2E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
