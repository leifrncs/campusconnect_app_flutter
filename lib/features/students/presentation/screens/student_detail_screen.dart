import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/app_pill_badge.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/student.dart';
import '../providers/student_provider.dart';

/// Displays detailed information for a single [Student].
class StudentDetailScreen extends ConsumerWidget {
  final int studentId;

  const StudentDetailScreen({super.key, required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cached = ref.watch(studentByIdProvider(studentId));
    if (cached != null) {
      return _buildScaffold(context, cached);
    }

    final remoteAsync = ref.watch(studentDetailFallbackProvider(studentId));
    return remoteAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'Could not load student',
          subtitle: err.toString(),
          action: TextButton(
            onPressed: () =>
                ref.invalidate(studentDetailFallbackProvider(studentId)),
            child: const Text('Retry'),
          ),
        ),
      ),
      data: (student) => _buildScaffold(context, student),
    );
  }

  Widget _buildScaffold(BuildContext context, Student student) {
    final initial = student.name.trim().isNotEmpty
        ? student.name.trim()[0].toUpperCase()
        : '?';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Profile'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(
              '/students/${student.id}/edit',
              extra: student,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.primarySoft,
                            width: 3,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 38,
                          backgroundColor: AppTheme.primary,
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 32,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        student.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        student.email,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.mutedInk,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          AppPillBadge(
                            label: '${student.course} · Year ${student.yearLevel}',
                            color: AppTheme.primary,
                            icon: Icons.school_outlined,
                          ),
                          if (student.studentNumber != null &&
                              student.studentNumber!.isNotEmpty)
                            AppPillBadge(
                              label: student.studentNumber!,
                              color: AppTheme.mutedInk,
                              icon: Icons.badge_outlined,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _DetailCard(student: student),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final Student student;
  const _DetailCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Academic Record',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            _row(Icons.person_outline, 'Full Name', student.name),
            const Divider(),
            _row(Icons.email_outlined, 'Email', student.email),
            const Divider(),
            _row(Icons.school_outlined, 'Course', student.course),
            const Divider(),
            _row(
              Icons.format_list_numbered,
              'Year Level',
              'Year ${student.yearLevel}',
            ),
            const Divider(),
            _row(
              Icons.badge_outlined,
              'Student Number',
              student.studentNumber ?? '—',
            ),
            const Divider(),
            _row(
              Icons.calendar_today_outlined,
              'Enrolled',
              DateFormatter.formatIsoDate(student.createdAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primarySoft.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppTheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
