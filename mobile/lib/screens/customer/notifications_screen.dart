import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/notification_model.dart';
import '../../services/auth_service.dart';
import '../../services/firebase_notification_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/customer_app_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _notificationService = NotificationService();

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<RemoteMessage>? _fcmSub;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
    _fcmSub = FirebaseNotificationService().onForegroundMessage.listen((_) {
      if (mounted) _fetchNotifications();
    });
  }

  @override
  void dispose() {
    _fcmSub?.cancel();
    super.dispose();
  }

  Future<void> _fetchNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _notificationService.getNotifications();
      if (mounted) {
        setState(() {
          _notifications = res['notifications'] as List<NotificationModel>;
          _unreadCount = res['unreadCount'] as int;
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

  Future<void> _markAllRead() async {
    try {
      await _notificationService.markAllAsRead();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All notifications marked as read'),
            backgroundColor: AppTheme.primaryColor,
            duration: Duration(seconds: 2),
          ),
        );
      }
      await _fetchNotifications();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to mark all read: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<bool> _confirmAndDeleteSingle(NotificationModel notif) async {
    try {
      await _notificationService.deleteNotification(notif.id);
      if (mounted) {
        setState(() {
          _notifications.removeWhere((n) => n.id == notif.id);
          if (notif.isUnread && _unreadCount > 0) {
            _unreadCount--;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification deleted'),
            backgroundColor: AppTheme.primaryColor,
            duration: Duration(seconds: 2),
          ),
        );
      }
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
      return false;
    }
  }

  Future<void> _confirmClearAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Clear All Notifications?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: Text(
          'This will permanently remove all your notifications.',
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: AppTheme.subtitleColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await _notificationService.clearAllNotifications();
      if (mounted) {
        setState(() {
          _notifications.clear();
          _unreadCount = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All notifications cleared'),
            backgroundColor: AppTheme.primaryColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to clear notifications: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  List<Widget> _buildHeaderActions() {
    return [
      if (_unreadCount > 0)
        TextButton(
          onPressed: _markAllRead,
          child: Text(
            'Read All',
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryColor,
            ),
          ),
        ),
      if (_notifications.isNotEmpty)
        TextButton.icon(
          onPressed: _confirmClearAll,
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppTheme.errorColor,
            size: 18,
          ),
          label: Text(
            'Clear All',
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.errorColor,
            ),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final isMerchant = user?.isMerchant == true;
    final headerActions = _buildHeaderActions();

    final PreferredSizeWidget appBar = isMerchant
        ? AppBar(
            backgroundColor: Colors.white,
            elevation: 0.5,
            centerTitle: false,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: AppTheme.textColor,
              ),
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  context.go('/merchant/dashboard');
                }
              },
            ),
            title: Text(
              'Notifications',
              style: GoogleFonts.poppins(
                color: AppTheme.textColor,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            actions: headerActions,
          )
        : CustomerAppBar(
            title: 'Notifications',
            showBack: true,
            actions: headerActions,
          );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FC),
      appBar: appBar,
      body: RefreshIndicator(
        onRefresh: _fetchNotifications,
        color: AppTheme.primaryColor,
        child: _isLoading
            ? const LoadingView(message: 'Loading notifications...')
            : _errorMessage != null
                ? ErrorView(
                    message: _errorMessage!,
                    onRetry: _fetchNotifications,
                  )
                : _notifications.isEmpty
                    ? const EmptyState(
                        title: 'No Notifications',
                        message: 'You have no system or booking notifications.',
                        icon: Icons.notifications_off_outlined,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _notifications.length,
                        itemBuilder: (context, index) {
                          final notif = _notifications[index];
                          return Dismissible(
                            key: ValueKey(notif.id),
                            direction: DismissDirection.horizontal,
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: AppTheme.errorColor,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              alignment: Alignment.centerLeft,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Delete',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            secondaryBackground: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: AppTheme.errorColor,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              alignment: Alignment.centerRight,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Delete',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            confirmDismiss: (_) =>
                                _confirmAndDeleteSingle(notif),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: notif.isUnread
                                    ? const Color(0xFFF1EEFA)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: notif.isUnread
                                      ? AppTheme.primaryColor
                                          .withValues(alpha: 0.25)
                                      : const Color(0xFFEEF2F6),
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: notif.isUnread
                                      ? AppTheme.primaryColor
                                          .withValues(alpha: 0.14)
                                      : const Color(0xFFF1F5F9),
                                  child: Icon(
                                    Icons.notifications_rounded,
                                    color: notif.isUnread
                                        ? AppTheme.primaryColor
                                        : AppTheme.subtitleColor,
                                  ),
                                ),
                                title: Text(
                                  notif.title,
                                  style: GoogleFonts.poppins(
                                    fontWeight: notif.isUnread
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    fontSize: 14,
                                    color: AppTheme.textColor,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 3.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        notif.message,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12.5,
                                          color: AppTheme.subtitleColor,
                                        ),
                                      ),
                                      if (notif.createdAt != null) ...[
                                        const SizedBox(height: 5),
                                        Text(
                                          () {
                                            final parsed = DateTime.tryParse(
                                                notif.createdAt!);
                                            if (parsed == null) {
                                              return notif.createdAt!;
                                            }
                                            final dt = parsed.toLocal();
                                            final h = dt.hour % 12 == 0
                                                ? 12
                                                : dt.hour % 12;
                                            final m = dt.minute
                                                .toString()
                                                .padLeft(2, '0');
                                            final ampm =
                                                dt.hour >= 12 ? 'PM' : 'AM';
                                            const months = [
                                              'Jan', 'Feb', 'Mar', 'Apr',
                                              'May', 'Jun', 'Jul', 'Aug',
                                              'Sep', 'Oct', 'Nov', 'Dec'
                                            ];
                                            return '$h:$m $ampm • ${dt.day} ${months[dt.month - 1]}';
                                          }(),
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.subtitleColor
                                                .withValues(alpha: 0.8),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                onTap: () async {
                                  if (notif.isUnread) {
                                    await _notificationService
                                        .markAsRead(notif.id);
                                    _fetchNotifications();
                                  }
                                  if (!context.mounted) return;
                                  if (notif.relatedId != null &&
                                      notif.relatedId!.isNotEmpty) {
                                    if (isMerchant) {
                                      if (notif.type == 'booking') {
                                        context.push(
                                          '/merchant/booking-details/${notif.relatedId}',
                                        );
                                      }
                                    } else {
                                      if (notif.type == 'booking') {
                                        context.push(
                                          '/customer/booking-details/${notif.relatedId}',
                                        );
                                      }
                                    }
                                  }
                                },
                              ),
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
