import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_theme.dart';
import '../services/cart_service.dart';

/// Unified clean lavender-white header component for Customer pages.
/// Matches the Home Screen color palette (#F8F8FC + #5B21B6 + crisp circular actions).
class CustomerGradientHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final bool showCartAndNotifications;
  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  const CustomerGradientHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = false,
    this.onBack,
    this.actions,
    this.showCartAndNotifications = true,
    this.child,
    this.padding,
    this.borderRadius = 24.0,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final cartService = CartService();

    List<Widget> effectiveActions = actions ?? [];
    if (actions == null && showCartAndNotifications) {
      effectiveActions = [
        ListenableBuilder(
          listenable: cartService,
          builder: (context, _) {
            final count = cartService.itemCount;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                _HeaderCircleButton(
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
        const SizedBox(width: 8),
        _HeaderCircleButton(
          icon: Icons.notifications_none_rounded,
          onPressed: () => context.push('/customer/notifications'),
        ),
      ];
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(borderRadius),
            bottomRight: Radius.circular(borderRadius),
          ),
          border: Border(
            bottom: BorderSide(
              color: AppTheme.borderColor.withValues(alpha: 0.7),
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF060B28).withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: -30,
              right: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.primaryColor.withValues(alpha: 0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: padding ??
                  EdgeInsets.only(
                    top: topPadding + 12,
                    left: 20,
                    right: 20,
                    bottom: child != null ? 18 : 16,
                  ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (showBack) ...[
                        _HeaderCircleButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onPressed: onBack ??
                              () {
                                if (Navigator.canPop(context)) {
                                  Navigator.pop(context);
                                } else {
                                  context.go('/customer/home');
                                }
                              },
                        ),
                        const SizedBox(width: 10),
                      ] else ...[
                        Container(
                          width: 4,
                          height: 22,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textColor,
                            letterSpacing: -0.3,
                            height: 1.15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (effectiveActions.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: effectiveActions,
                        ),
                    ],
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.subtitleColor,
                      ),
                    ),
                  ],
                  if (child != null) ...[
                    const SizedBox(height: 16),
                    child!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _HeaderCircleButton({
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8F8FC),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Icon(
            icon,
            color: AppTheme.textColor,
            size: 19,
          ),
        ),
      ),
    );
  }
}
