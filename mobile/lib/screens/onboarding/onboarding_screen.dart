import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_theme.dart';
import '../../services/auth_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _slides = <_OnboardingData>[
    _OnboardingData(
      icon: Icons.event_available_rounded,
      badge: 'EVENTS',
      title: 'Discover Events\nNear You',
      subtitle:
          'Find concerts, sports, festivals, and curated local experiences in one place.',
      topChipIcon: Icons.music_note_rounded,
      topChipLabel: 'Live Music',
      bottomChipIcon: Icons.confirmation_number_rounded,
      bottomChipLabel: 'Instant Tickets',
    ),
    _OnboardingData(
      icon: Icons.storefront_rounded,
      badge: 'SERVICES',
      title: 'Book Trusted\nEvent Services',
      subtitle:
          'Hire verified decorators, caterers, photographers, and venues with transparent pricing.',
      topChipIcon: Icons.verified_rounded,
      topChipLabel: 'Verified Pros',
      bottomChipIcon: Icons.camera_alt_rounded,
      bottomChipLabel: 'Decor & Media',
    ),
    _OnboardingData(
      icon: Icons.notifications_active_rounded,
      badge: 'REALTIME',
      title: 'Instant Checkout\n& Live Updates',
      subtitle:
          'Pay securely, track your bookings in real time, and get instant status notifications.',
      topChipIcon: Icons.account_balance_wallet_rounded,
      topChipLabel: 'Fast Pay',
      bottomChipIcon: Icons.bolt_rounded,
      bottomChipLabel: 'Live Alerts',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finishToLogin() {
    AuthService().completeOnboarding();
    context.go('/login');
  }

  void _onNextPressed() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishToLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _slides.length - 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar: Logo + Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/images/eventoza_logo.png',
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'EVENTOZA',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textColor,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                    if (!isLastPage)
                      TextButton(
                        onPressed: _finishToLogin,
                        child: Text(
                          'Skip',
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.subtitleColor,
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 40),
                  ],
                ),
              ),

              // 3 Clean Slides
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    return _OnboardingSlide(data: _slides[index]);
                  },
                ),
              ),

              // Bottom Page Indicator + Primary Button
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (index) {
                        final active = index == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active
                                ? AppTheme.primaryColor
                                : const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _onNextPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLastPage ? 'Get Started' : 'Continue',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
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
    );
  }
}

class _OnboardingData {
  final IconData icon;
  final String badge;
  final String title;
  final String subtitle;
  final IconData topChipIcon;
  final String topChipLabel;
  final IconData bottomChipIcon;
  final String bottomChipLabel;

  const _OnboardingData({
    required this.icon,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.topChipIcon,
    required this.topChipLabel,
    required this.bottomChipIcon,
    required this.bottomChipLabel,
  });
}

class _OnboardingSlide extends StatelessWidget {
  final _OnboardingData data;

  const _OnboardingSlide({required this.data});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
          // Editorial Hero Showcase Card
          Container(
            width: double.infinity,
            height: 228,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF5F2FF), Color(0xFFEDE9FE)],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFE4DDFB)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Subtle decorative circles
                Positioned(
                  top: -24,
                  right: -24,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -28,
                  left: -20,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                // Central Gradient Icon Card
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.30),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    data.icon,
                    size: 42,
                    color: Colors.white,
                  ),
                ),
                // Top-Right Floating Pill
                Positioned(
                  top: 20,
                  right: 18,
                  child: _FloatingPill(
                    icon: data.topChipIcon,
                    label: data.topChipLabel,
                  ),
                ),
                // Bottom-Left Floating Pill
                Positioned(
                  bottom: 20,
                  left: 18,
                  child: _FloatingPill(
                    icon: data.bottomChipIcon,
                    label: data.bottomChipLabel,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Category Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EEFA),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              data.badge,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: AppTheme.primaryColor,
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Title
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: AppTheme.textColor,
              height: 1.2,
              letterSpacing: -0.5,
            ),
          ),

          const SizedBox(height: 12),

          // Subtitle
          Text(
            data.subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppTheme.subtitleColor,
              height: 1.5,
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _FloatingPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FloatingPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDE9FE)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: const Color(0xFFF1EEFA),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 14, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
        ],
      ),
    );
  }
}
