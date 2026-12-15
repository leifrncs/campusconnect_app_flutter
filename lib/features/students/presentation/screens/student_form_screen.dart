import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/student.dart';
import '../providers/student_provider.dart';

/// Create or edit form for a [Student] record with client & server validation.
class StudentFormScreen extends ConsumerStatefulWidget {
  /// Pass an existing [student] for edit mode; null for create mode.
  final Student? student;
  final int? studentId;

  const StudentFormScreen({
    super.key,
    this.student,
    this.studentId,
  });

  @override
  ConsumerState<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends ConsumerState<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(text: widget.student?.name);
  late final _emailCtrl = TextEditingController(text: widget.student?.email);
  late final _courseCtrl = TextEditingController(text: widget.student?.course);
  late final _snumCtrl =
      TextEditingController(text: widget.student?.studentNumber);
  late int _yearLevel = widget.student?.yearLevel ?? 1;
  bool _isSaving = false;
  bool _initializedFromRemote = false;

  bool get _isEdit => widget.student != null || widget.studentId != null;

  void _populateFromStudent(Student s) {
    if (_initializedFromRemote) return;
    _initializedFromRemote = true;
    _nameCtrl.text = s.name;
    _emailCtrl.text = s.email;
    _courseCtrl.text = s.course;
    _snumCtrl.text = s.studentNumber ?? '';
    _yearLevel = s.yearLevel;
  }

  Future<void> _submit(int? targetId) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final data = {
      'name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'course': _courseCtrl.text.trim(),
      'year_level': _yearLevel,
      'student_number':
          _snumCtrl.text.trim().isEmpty ? null : _snumCtrl.text.trim(),
    };

    try {
      if (targetId != null) {
        await ref
            .read(studentListProvider.notifier)
            .updateStudent(targetId, data);
      } else {
        await ref.read(studentListProvider.notifier).createStudent(data);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Student ${targetId != null ? "updated" : "created"} successfully!',
            ),
          ),
        );
        context.pop();
      }
    } on ClientException catch (e) {
      _showError(e.message, validationErrors: e.errors);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String msg, {Map<String, dynamic>? validationErrors}) {
    if (!mounted) return;
    final detail = validationErrors?.entries.map((e) {
      final value = e.value;
      final joined = value is List ? value.join(', ') : value.toString();
      return '${e.key}: $joined';
    }).join('\n');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(detail != null && detail.isNotEmpty ? detail : msg),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Student? resolvedStudent = widget.student;
    if (resolvedStudent == null && widget.studentId != null) {
      resolvedStudent = ref.watch(studentByIdProvider(widget.studentId!));
      if (resolvedStudent != null) {
        _populateFromStudent(resolvedStudent);
      } else {
        final asyncStudent =
            ref.watch(studentDetailFallbackProvider(widget.studentId!));
        return asyncStudent.when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit Student')),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (err, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit Student')),
            body: Center(child: Text(err.toString())),
          ),
          data: (s) {
            _populateFromStudent(s);
            return _buildForm(context, s.id);
          },
        );
      }
    }

    return _buildForm(context, resolvedStudent?.id);
  }

  Widget _buildForm(BuildContext context, int? targetId) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Student' : 'New Student'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isEdit
                            ? 'Update Student Information'
                            : 'Student Registration',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Fields marked with * are required.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.mutedInk,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full Name *',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        textCapitalization: TextCapitalization.words,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Name is required.'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Email Address *',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Email is required.';
                          }
                          if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.]+$')
                              .hasMatch(v.trim())) {
                            return 'Enter a valid email.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _courseCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Course *',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                        textCapitalization: TextCapitalization.characters,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Course is required.'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: _yearLevel,
                        decoration: const InputDecoration(
                          labelText: 'Year Level *',
                          prefixIcon: Icon(Icons.format_list_numbered),
                        ),
                        items: List.generate(
                          5,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('Year ${i + 1}'),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) setState(() => _yearLevel = v);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _snumCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Student Number (optional)',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _isSaving ? null : () => _submit(targetId),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(_isEdit ? Icons.save_outlined : Icons.add),
                        label: Text(
                          _isEdit ? 'Save Changes' : 'Create Student',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _courseCtrl.dispose();
    _snumCtrl.dispose();
    super.dispose();
  }
}
