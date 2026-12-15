import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/network/dio_client.dart';
import '../models/event.dart';
import '../services/api_service.dart';
import '../shared/widgets/app_pill_badge.dart';
import '../shared/widgets/empty_state.dart';

/// Displays live events from GET /api/v1/events with RSVP functionality.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  bool _isLoading = true;
  String? _error;
  List<Event> _events = [];
  final Set<int> _rsvpInProgress = {};

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService().getEvents();
      if (!mounted) return;
      setState(() {
        _events = data;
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

  Future<void> _rsvp(Event event) async {
    setState(() => _rsvpInProgress.add(event.id));
    try {
      await ApiService().rsvpToEvent(event.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('RSVP confirmed for "${event.title}"!'),
          backgroundColor: Colors.green.shade700,
        ),
      );
      _loadEvents();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = e.response?.data?['message'] as String? ?? 'RSVP failed.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _rsvpInProgress.remove(event.id));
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
        title: 'Could not load events',
        subtitle: _error!,
        action: FilledButton.tonalIcon(
          onPressed: _loadEvents,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Retry'),
        ),
      );
    }
    if (_events.isEmpty) {
      return const EmptyState(
        icon: Icons.event_outlined,
        title: 'No upcoming events',
        subtitle: 'Check back later for campus activities.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _events.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (ctx, i) => _EventCard(
          event: _events[i],
          rsvpInProgress: _rsvpInProgress.contains(_events[i].id),
          onRsvp: () => _rsvp(_events[i]),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.rsvpInProgress,
    required this.onRsvp,
  });

  final Event event;
  final bool rsvpInProgress;
  final VoidCallback onRsvp;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final capacityPercent =
        e.capacity > 0 ? (e.rsvpCount / e.capacity).clamp(0.0, 1.0) : 0.0;
    final progressColor = capacityPercent > 0.8
        ? Colors.red.shade600
        : capacityPercent > 0.5
            ? Colors.orange.shade600
            : Colors.green.shade600;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    e.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AppPillBadge(
                  label: e.isFree ? 'FREE' : 'PAID',
                  color: e.isFree ? Colors.green.shade700 : Colors.amber.shade800,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              e.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.mutedInk, height: 1.4),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _meta(Icons.calendar_today_outlined, '${e.date} · ${e.timeStart}'),
                _meta(Icons.location_on_outlined, e.location),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${e.rsvpCount} / ${e.capacity} RSVPs',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: capacityPercent,
                        backgroundColor: AppTheme.border,
                        valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                if (e.isFull)
                  AppPillBadge(
                    label: 'Full',
                    color: AppTheme.mutedInk,
                  )
                else
                  FilledButton(
                    onPressed: rsvpInProgress ? null : onRsvp,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                    ),
                    child: rsvpInProgress
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('RSVP'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.mutedInk),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
            ),
          ),
        ],
      );
}
