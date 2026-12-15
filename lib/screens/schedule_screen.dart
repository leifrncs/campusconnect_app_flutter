import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/network/dio_client.dart';
import '../models/schedule.dart';
import '../services/api_service.dart';
import '../shared/widgets/app_pill_badge.dart';
import '../shared/widgets/empty_state.dart';

/// Tabbed weekly schedule view — one tab per day from GET /api/v1/schedules.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  String? _error;
  ScheduleData? _schedule;
  late TabController _tabController;
  bool _tabControllerInitialized = false;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService().getSchedule();
      if (!mounted) return;
      if (_tabControllerInitialized) {
        _tabController.dispose();
      }
      _tabController = TabController(
        length: data.weeklySchedule.length,
        vsync: this,
        initialIndex: _getTodayIndex(data.weeklySchedule),
      );
      _tabControllerInitialized = true;
      setState(() {
        _schedule = data;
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

  int _getTodayIndex(List<DaySchedule> days) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final today = weekdays[DateTime.now().weekday - 1];
    final idx = days.indexWhere((d) => d.day == today);
    return idx == -1 ? 0 : idx;
  }

  String _formatTime(dynamic t) {
    if (t == null) return '?';
    final str = t.toString().trim();
    final parts = str.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]);
      final min = parts[1];
      if (hour != null) {
        final period = hour >= 12 ? 'PM' : 'AM';
        final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
        return '$h12:$min $period';
      }
      return '${parts[0]}:$min';
    }
    return str;
  }

  @override
  void dispose() {
    if (_tabControllerInitialized) _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could not load schedule',
        subtitle: _error!,
        action: FilledButton.tonalIcon(
          onPressed: _loadSchedule,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Retry'),
        ),
      );
    }

    if (_schedule == null || _schedule!.weeklySchedule.isEmpty) {
      return const EmptyState(
        icon: Icons.calendar_today_outlined,
        title: 'No schedule data available',
        subtitle: 'Your weekly classes will appear here.',
      );
    }

    final days = _schedule!.weeklySchedule;
    final summary = _schedule!.summary;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Card(
            color: AppTheme.primarySoft.withValues(alpha: 0.45),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.school_rounded,
                    size: 18,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${summary["total_subjects"] ?? "—"} subjects · '
                      '${summary["total_units"] ?? "—"} units · '
                      '${summary["school_year"] ?? ""} '
                      '${summary["semester"] ?? ""} Sem',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AppPillBadge(
                    label: _schedule!.student['name'] as String? ?? '',
                    color: AppTheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
        Material(
          color: AppTheme.surface,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.mutedInk,
            indicatorColor: AppTheme.primary,
            indicatorWeight: 3,
            dividerColor: AppTheme.border,
            tabs: days
                .map((d) => Tab(text: d.day.substring(0, 3).toUpperCase()))
                .toList(),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: days.map(_buildDayView).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDayView(DaySchedule day) {
    if (day.classes.isEmpty) {
      return EmptyState(
        icon: Icons.weekend_outlined,
        title: 'No classes on ${day.day}',
        subtitle: 'Enjoy your free time.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: day.classes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final c = day.classes[i];
        final code = c['subject_code'] as String? ?? 'XX';
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppTheme.primarySoft,
                  child: Text(
                    code.length >= 2 ? code.substring(0, 2) : code,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c['subject_name'] as String? ?? code,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          _chip(
                            Icons.access_time_rounded,
                            '${_formatTime(c["time_start"])} – ${_formatTime(c["time_end"])}',
                          ),
                          _chip(
                            Icons.location_on_outlined,
                            c['room'] as String? ?? '—',
                          ),
                          if (c['instructor'] != null)
                            _chip(
                              Icons.person_outline,
                              c['instructor'] as String,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _chip(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.mutedInk),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(fontSize: 12, color: AppTheme.mutedInk),
          ),
        ],
      );
}
