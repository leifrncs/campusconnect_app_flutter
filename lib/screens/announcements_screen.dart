import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/network/dio_client.dart';
import '../models/announcement.dart';
import '../services/api_service.dart';
import '../shared/widgets/app_pill_badge.dart';
import '../shared/widgets/empty_state.dart';

/// Displays live announcements from GET /api/v1/announcements.
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  bool _isLoading = true;
  String? _error;
  List<Announcement> _announcements = [];

  @override
  void initState() {
    super.initState();
    _loadAnnouncements();
  }

  Future<void> _loadAnnouncements() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService().getAnnouncements();
      if (!mounted) return;
      setState(() {
        _announcements = data;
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could not load announcements',
        subtitle: _error!,
        action: FilledButton.tonalIcon(
          onPressed: _loadAnnouncements,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Retry'),
        ),
      );
    }
    if (_announcements.isEmpty) {
      return const EmptyState(
        icon: Icons.campaign_outlined,
        title: 'No announcements yet',
        subtitle: 'Campus announcements will appear here.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAnnouncements,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _announcements.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (ctx, i) =>
            _AnnouncementCard(announcement: _announcements[i]),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.announcement});

  final Announcement announcement;

  Color get _priorityColor {
    switch (announcement.priority) {
      case 'high':
        return Colors.red.shade600;
      case 'low':
        return Colors.green.shade600;
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: a.isPinned
              ? _priorityColor.withValues(alpha: 0.45)
              : AppTheme.border,
          width: a.isPinned ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: _priorityColor.withValues(alpha: 0.12),
                  child: Icon(
                    a.isPinned
                        ? Icons.push_pin_rounded
                        : Icons.campaign_rounded,
                    size: 18,
                    color: _priorityColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        a.createdAt.length >= 10
                            ? a.createdAt.substring(0, 10)
                            : a.createdAt,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              a.body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF334155),
                height: 1.45,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                AppPillBadge(label: a.category, color: AppTheme.mutedInk),
                AppPillBadge(
                  label: a.priority.toUpperCase(),
                  color: _priorityColor,
                ),
                if (a.isPinned)
                  AppPillBadge(
                    label: 'Pinned',
                    color: Colors.orange.shade700,
                    icon: Icons.push_pin_outlined,
                  ),
                if (a.user != null)
                  AppPillBadge(
                    label: 'by ${a.user!["name"]}',
                    color: Colors.indigo,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
