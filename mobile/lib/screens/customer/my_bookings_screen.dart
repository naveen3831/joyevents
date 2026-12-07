import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../services/cart_service.dart';
import '../../widgets/booking_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  final BookingService _bookingService = BookingService();

  List<BookingModel> _allBookings = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    if (AuthService().isAuthenticated) {
      _fetchBookings();
    } else {
      _isLoading = false;
    }
  }

  Future<void> _fetchBookings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _bookingService.getMyBookings();
      if (mounted) {
        setState(() {
          _allBookings = list;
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

  List<BookingModel> _filterBookings(int tabIndex) {
    final upcomingList =
        _allBookings.where((b) => b.isUpcomingOrActive).toList();
    final completedList = _allBookings.where((b) => b.isCompleted).toList();
    final cancelledList = _allBookings.where((b) => b.isCancelled).toList();

    upcomingList.sort((a, b) {
      final dateA = a.scheduledDateTime;
      final dateB = b.scheduledDateTime;
      if (dateA != null && dateB != null) return dateA.compareTo(dateB);
      if (dateA != null) return -1;
      if (dateB != null) return 1;
      return 0;
    });

    completedList.sort((a, b) {
      final dateA = a.scheduledDateTime ?? a.createdAtDateTime;
      final dateB = b.scheduledDateTime ?? b.createdAtDateTime;
      if (dateA != null && dateB != null) return dateB.compareTo(dateA);
      if (dateA != null) return -1;
      if (dateB != null) return 1;
      return 0;
    });

    cancelledList.sort((a, b) {
      final dateA = a.scheduledDateTime ?? a.createdAtDateTime;
      final dateB = b.scheduledDateTime ?? b.createdAtDateTime;
      if (dateA != null && dateB != null) return dateB.compareTo(dateA);
      if (dateA != null) return -1;
      if (dateB != null) return 1;
      return 0;
    });

    switch (tabIndex) {
      case 1:
        return upcomingList;
      case 2:
        return completedList;
      case 3:
        return cancelledList;
      default:
        return [...upcomingList, ...completedList, ...cancelledList];
    }
  }

  Widget _buildTopBar(double topPadding, CartService cartService) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, topPadding + 14, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Bookings',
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
                  'Manage and track your event bookings',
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
                        onPressed: () => context.push('/customer/cart'),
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
                onPressed: () => context.push('/customer/notifications'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = AuthService().isAuthenticated;
    final topPadding = MediaQuery.of(context).padding.top;
    final cartService = CartService();

    if (!isAuthenticated) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: const Color(0xFFF8F8FC),
          body: Column(
            children: [
              _buildTopBar(topPadding, cartService),
              Expanded(
                child: EmptyState(
                  icon: Icons.lock_outline_rounded,
                  title: 'Sign in to view bookings',
                  message:
                      'You are browsing in Guest Mode. Sign in to book events, services, and track your reservations.',
                  action: ElevatedButton(
                    onPressed: () => context.push('/login'),
                    child: const Text('Sign In'),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = _filterBookings(_selectedTab);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FC),
        body: Stack(
          children: [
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
                _buildTopBar(topPadding, cartService),
                const SizedBox(height: 18),

                // ── PILL TAB BAR ───────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF060B28).withValues(alpha: 0.04),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _TabPill(
                            label: 'All (${_allBookings.length})',
                            isSelected: _selectedTab == 0,
                            onTap: () => setState(() => _selectedTab = 0),
                          ),
                          _TabPill(
                            icon: Icons.calendar_today_outlined,
                            label: 'Upcoming',
                            isSelected: _selectedTab == 1,
                            onTap: () => setState(() => _selectedTab = 1),
                          ),
                          _TabPill(
                            icon: Icons.check_circle_outline_rounded,
                            label: 'Completed',
                            isSelected: _selectedTab == 2,
                            onTap: () => setState(() => _selectedTab = 2),
                          ),
                          _TabPill(
                            icon: Icons.cancel_outlined,
                            label: 'Cancelled',
                            isSelected: _selectedTab == 3,
                            onTap: () => setState(() => _selectedTab = 3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── BOOKINGS LIST ──────────────────────────────────────────
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchBookings,
                    child: _isLoading
                        ? const LoadingView(message: 'Loading your bookings...')
                        : _errorMessage != null
                            ? ErrorView(
                                message: _errorMessage!,
                                onRetry: _fetchBookings,
                              )
                            : filtered.isEmpty
                                ? EmptyState(
                                    title: 'No Bookings Found',
                                    message:
                                        'You don\'t have any bookings in this category yet.',
                                    icon: Icons.receipt_long_outlined,
                                    action: ElevatedButton(
                                      onPressed: () =>
                                          context.go('/customer/events'),
                                      child: const Text('Explore Events'),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 2, 20, 24),
                                    itemCount: filtered.length,
                                    itemBuilder: (context, index) {
                                      final booking = filtered[index];
                                      return BookingCard(
                                        booking: booking,
                                        onTap: () async {
                                          await context.push(
                                            '/customer/booking-details/${booking.id}',
                                            extra: booking,
                                          );
                                          _fetchBookings();
                                        },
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

class _TabPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabPill({
    this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : AppTheme.textColor,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : AppTheme.textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
