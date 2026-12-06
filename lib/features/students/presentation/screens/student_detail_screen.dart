import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/date_formatter.dart';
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
        title: Text(student.name),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(
              '/students/${student.id}/edit',
              extra: student,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 40,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _DetailCard(student: student),
        ],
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
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _row(context, Icons.person_outline, 'Full Name', student.name),
            _row(context, Icons.email_outlined, 'Email', student.email),
            _row(context, Icons.school_outlined, 'Course', student.course),
            _row(
              context,
              Icons.format_list_numbered,
              'Year Level',
              'Year ${student.yearLevel}',
            ),
            _row(
              context,
              Icons.badge_outlined,
              'Student Number',
              student.studentNumber ?? '—',
            ),
            _row(
              context,
              Icons.calendar_today_outlined,
              'Enrolled',
              DateFormatter.formatIsoDate(student.createdAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext ctx, IconData icon, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Theme.of(ctx).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(ctx)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: Colors.grey),
                  ),
                  Text(value, style: Theme.of(ctx).textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      );
}
