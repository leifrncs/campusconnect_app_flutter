import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_pill_badge.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/loading_shimmer.dart';
import '../../domain/entities/student.dart';
import '../providers/student_provider.dart';

/// Paginated, searchable list of students with pull-to-refresh and optimistic delete.
class StudentListScreen extends ConsumerStatefulWidget {
  /// Automatically focuses the search field when opened from HomeScreen search icon.
  final bool autoFocusSearch;

  const StudentListScreen({super.key, this.autoFocusSearch = false});

  @override
  ConsumerState<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends ConsumerState<StudentListScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    if (widget.autoFocusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(studentListProvider.notifier).loadMore();
    }
  }

  void _onSearch(String value, {bool immediate = false}) {
    _debounce?.cancel();
    if (immediate) {
      ref.read(studentSearchProvider.notifier).state = value;
      ref.read(studentListProvider.notifier).fetchStudents(search: value);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref.read(studentSearchProvider.notifier).state = value;
      ref.read(studentListProvider.notifier).fetchStudents(search: value);
    });
  }

  Future<void> _confirmDelete(BuildContext ctx, Student student) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Student'),
        content: Text('Remove ${student.name}? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && ctx.mounted) {
      try {
        await ref.read(studentListProvider.notifier).deleteStudent(student.id);
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(content: Text('${student.name} deleted.')),
          );
        }
      } catch (_) {
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete student.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(68),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: TextField(
                  controller: _searchCtrl,
                  focusNode: _searchFocusNode,
                  onChanged: (value) {
                    setState(() {});
                    _onSearch(value);
                  },
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search by name, email, course, or ID...',
                    hintStyle: const TextStyle(color: AppTheme.mutedInk),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppTheme.mutedInk,
                    ),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                              _onSearch('', immediate: true);
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppTheme.canvas,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppTheme.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppTheme.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide:
                          const BorderSide(color: AppTheme.primary, width: 1.5),
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
            ],
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(studentListProvider.notifier)
            .fetchStudents(search: _searchCtrl.text),
        child: Builder(
          builder: (context) {
            if (state.isLoading) return const LoadingShimmer();

            if (state.error != null && state.students.isEmpty) {
              return EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load students',
                subtitle: state.error!,
                action: FilledButton.tonalIcon(
                  onPressed: () => ref
                      .read(studentListProvider.notifier)
                      .fetchStudents(search: _searchCtrl.text),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              );
            }

            if (state.students.isEmpty) {
              return const EmptyState(
                icon: Icons.school_outlined,
                title: 'No students found',
                subtitle: 'Tap + to add a student or adjust your search.',
              );
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      AppPillBadge(
                        label:
                            '${state.total} student${state.total == 1 ? "" : "s"}',
                        color: AppTheme.primary,
                        icon: Icons.people_alt_outlined,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount:
                        state.students.length + (state.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      if (i == state.students.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final s = state.students[i];
                      return _StudentCard(
                        student: s,
                        onTap: () => context.push('/students/${s.id}'),
                        onEdit: () => context.push(
                          '/students/${s.id}/edit',
                          extra: s,
                        ),
                        onDelete: () => _confirmDelete(ctx, s),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/students/create'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Student'),
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }
}

class _StudentCard extends StatelessWidget {
  final Student student;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _StudentCard({
    required this.student,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final initial = student.name.trim().isNotEmpty
        ? student.name.trim()[0].toUpperCase()
        : '?';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.primarySoft,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      student.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        AppPillBadge(
                          label: '${student.course} · Year ${student.yearLevel}',
                          color: AppTheme.primary,
                        ),
                        if (student.studentNumber != null &&
                            student.studentNumber!.isNotEmpty)
                          AppPillBadge(
                            label: student.studentNumber!,
                            color: AppTheme.mutedInk,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: AppTheme.mutedInk,
                    ),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: Colors.red.shade600,
                    ),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
