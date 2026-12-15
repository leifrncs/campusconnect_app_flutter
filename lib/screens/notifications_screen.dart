import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/network/dio_client.dart';
import '../models/notification.dart';
import '../services/api_service.dart';
import '../shared/widgets/empty_state.dart';

/// Shows live notifications from GET /api/v1/notifications.
class NotificationsScreen extends StatefulWidget {
  final VoidCallback? onNotificationRead;

  const NotificationsScreen({super.key, this.onNotificationRead});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  String? _error;
  List<AppNotification> _notifications = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await ApiService().getNotifications();
      if (!mounted) return;
      final list = (result['notifications'] as List)
          .map((j) => AppNotification.fromJson(j as Map<String, dynamic>))
          .toList();
      setState(() {
        _notifications = list;
        _unreadCount = result['unread_count'] as int? ?? 0;
        _isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = DioClient.mapError(e).message;
        _isLoading = false;
      });
    }
  }

  Future<void> _markAsRead(AppNotification n) async {
    if (n.isRead) return;
    try {
      await ApiService().markNotificationRead(n.id);
      if (!mounted) return;
      setState(() {
        final idx = _notifications.indexWhere((x) => x.id == n.id);
        if (idx != -1) {
          _notifications[idx] =
              n.copyWithRead(DateTime.now().toIso8601String());
          _unreadCount = (_unreadCount - 1).clamp(0, 9999);
        }
      });
      widget.onNotificationRead?.call();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg =
          e.response?.data?['message'] as String? ?? 'Failed to mark as read.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _delete(AppNotification n) async {
    try {
      await ApiService().deleteNotification(n.id);
      if (!mounted) return;
      setState(() {
        _notifications.removeWhere((x) => x.id == n.id);
        if (!n.isRead) {
          _unreadCount = (_unreadCount - 1).clamp(0, 9999);
          widget.onNotificationRead?.call();
        }
      });
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = e.response?.data?['message'] as String? ?? 'Failed to delete.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'announcement':
        return AppTheme.primary;
      case 'event':
        return Colors.green.shade600;
      case 'schedule':
        return Colors.orange.shade600;
      default:
        return Colors.indigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could not load notifications',
        subtitle: _error!,
        action: FilledButton.tonalIcon(
          onPressed: _loadNotifications,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Retry'),
        ),
      );
    }

    if (_notifications.isEmpty) {
      return const EmptyState(
        icon: Icons.notifications_none_rounded,
        title: 'No notifications yet',
        subtitle: 'You are all caught up.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (ctx, i) {
          final n = _notifications[i];
          final color = _typeColor(n.type);
          return Dismissible(
            key: ValueKey(n.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              decoration: BoxDecoration(
                color: Colors.red.shade400,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.delete_outline, color: Colors.white),
            ),
            confirmDismiss: (_) async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogCtx) => AlertDialog(
                  title: const Text('Delete notification?'),
                  content: const Text('This action cannot be undone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogCtx, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogCtx, true),
                      child: const Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              return confirmed == true;
            },
            onDismissed: (_) => _delete(n),
            child: Card(
              color: n.isRead
                  ? AppTheme.surface
                  : AppTheme.primarySoft.withValues(alpha: 0.35),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(
                    n.isRead
                        ? Icons.notifications_none_rounded
                        : Icons.notifications_active_rounded,
                    color: color,
                    size: 20,
                  ),
                ),
                title: Text(
                  n.title,
                  style: TextStyle(
                    fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 3),
                    Text(
                      n.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        height: 1.35,
                        color: AppTheme.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.createdAt.length >= 16
                          ? n.createdAt.substring(0, 16).replaceAll('T', ' ')
                          : n.createdAt,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.mutedInk,
                      ),
                    ),
                  ],
                ),
                trailing: n.isRead
                    ? null
                    : const Icon(
                        Icons.circle,
                        color: AppTheme.primary,
                        size: 10,
                      ),
                onTap: () => _markAsRead(n),
                isThreeLine: true,
              ),
            ),
          );
        },
      ),
    );
  }
}
