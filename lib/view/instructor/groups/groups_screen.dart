import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/shared/badge.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/instructor_group.dart';
import '../../../models/profile.dart';
import '../../../providers/instructor_groups_provider.dart';
import '../../../providers/profile.dart';

class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(instructorGroupsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Groups',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showCreateGroupDialog(context, ref),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary.withOpacity(0.85),
                  foregroundColor: AppTheme.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Create',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          groupsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                'Failed to load groups: $e',
                style: const TextStyle(color: AppTheme.danger),
              ),
            ),
            data: (groups) {
              if (groups.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Text(
                      'No groups yet. Create your first group to get started.',
                      style: TextStyle(color: AppTheme.textMedium),
                    ),
                  ),
                );
              }

              return Column(
                children: groups.map((g) {
                  return _GroupCard(
                    group: g,
                    onEditName: () => _showEditGroupNameDialog(
                      context,
                      ref,
                      groupId: g.id,
                      initialName: g.name,
                    ),
                    onAddStudent: () => _showAddStudentDialog(
                      context,
                      groupId: g.id,
                      existingStudents: g.students,
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateGroupDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Create Group',
          style: TextStyle(color: AppTheme.textDark, fontWeight: FontWeight.w600),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Set the group name to create it.',
                style: TextStyle(color: AppTheme.textMedium, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                style: const TextStyle(color: AppTheme.textDark),
                decoration: InputDecoration(
                  labelText: 'Group name',
                  labelStyle: const TextStyle(color: AppTheme.textMedium),
                  filled: true,
                  fillColor: AppTheme.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Name is required';
                  if (value.length < 2) return 'Name is too short';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMedium)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final name = controller.text.trim();
              final instructorId = ref.read(profileProvider)?.id;
              if (instructorId == null) return;

              try {
                await Supabase.instance.client.from('groups').insert({
                  'name': name,
                  'userId': instructorId,
                });
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text('Failed to create group: $e'),
                    backgroundColor: AppTheme.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: AppTheme.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditGroupNameDialog(
    BuildContext context,
    WidgetRef ref, {
    required String groupId,
    required String initialName,
  }) async {
    final controller = TextEditingController(text: initialName);
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Edit Group Name',
          style: TextStyle(color: AppTheme.textDark, fontWeight: FontWeight.w600),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            style: const TextStyle(color: AppTheme.textDark),
            decoration: InputDecoration(
              labelText: 'Group name',
              labelStyle: const TextStyle(color: AppTheme.textMedium),
              filled: true,
              fillColor: AppTheme.inputFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.isEmpty) return 'Name is required';
              if (value.length < 2) return 'Name is too short';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMedium)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newName = controller.text.trim();
              try {
                await Supabase.instance.client
                    .from('groups')
                    .update({'name': newName})
                    .eq('id', groupId);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text('Failed to update name: $e'),
                    backgroundColor: AppTheme.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: AppTheme.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddStudentDialog(
    BuildContext context, {
    required String groupId,
    required List<Profile> existingStudents,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _AddStudentDialog(
        groupId: groupId,
        existingStudents: existingStudents,
      ),
    );
  }
}

class _GroupCard extends StatefulWidget { //changed 
  final InstructorGroup group;
  final VoidCallback onEditName;
  final VoidCallback onAddStudent;

  const _GroupCard({
    required this.group,
    required this.onEditName,
    required this.onAddStudent,
  });

   @override //added
  State<_GroupCard> createState() => _GroupCardState(); //added
}

class _GroupCardState extends State<_GroupCard> {//added
  Future<void> _removeStudent(BuildContext context, String universityId) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppTheme.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Remove Student',
        style: TextStyle(color: AppTheme.textDark, fontWeight: FontWeight.w600),
      ),
      content: const Text(
        'Are you sure you want to remove this student from the group?',
        style: TextStyle(color: AppTheme.textMedium),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel', style: TextStyle(color: AppTheme.textMedium)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.danger,
            foregroundColor: AppTheme.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Remove'),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  try {
    final groupRow = await Supabase.instance.client
        .from('groups')
        .select('student_data')
        .eq('id', widget.group.id)
        .single();

    final raw = groupRow['student_data'];
    final existing = <dynamic>[];
    if (raw is List) existing.addAll(raw);

    existing.removeWhere((e) {
      if (e is Map) return e['universityId']?.toString() == universityId;
      return false;
    });

    await Supabase.instance.client
        .from('groups')
        .update({'student_data': existing})
        .eq('id', widget.group.id);
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Failed to remove student: $e'),
        backgroundColor: AppTheme.error,
      ),
    );
  }
}
//added
 
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.group.name, //changed
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: widget.onEditName,
                  icon: const Icon(
                    Icons.edit_rounded,
                    color: AppTheme.primary,
                  ),
                  tooltip: 'Edit group name',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${widget.group.students.length} student${widget.group.students.length == 1 ? '' : 's'}',  //added
              style: const TextStyle(
                color: AppTheme.textMedium,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 14),

            if (widget.group.students.isEmpty) //added
              const Text(
                'No students in this group yet.',
                style: TextStyle(color: AppTheme.textLight),
              )
            else
              Column(
                children: widget.group.students.map((s) {  //added
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Row(
                        children: [
                          UserAvatar(name: s.name, role: s.role, size: 38),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textDark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  s.email,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMedium,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'University ID: ${s.universityId}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textLight,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          RoleBadge(s.role),
                          IconButton(
                              onPressed: () => _removeStudent(context, s.universityId),
                              icon: const Icon(Icons.person_remove_rounded, color: AppTheme.danger),
                              tooltip: 'Remove student',
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: widget.onAddStudent,
                icon: const Icon(Icons.person_add_rounded),
                label: const Text(
                  'Add Student',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary.withOpacity(0.85),
                  foregroundColor: AppTheme.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddStudentDialog extends StatefulWidget {
  final String groupId;
  final List<Profile> existingStudents;

  const _AddStudentDialog({
    required this.groupId,
    required this.existingStudents,
  });

  @override
  State<_AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<_AddStudentDialog> {
  final _universityIdCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  Profile? _foundStudent;
  String? _lookupError;
  bool _lookedUp = false;
  bool _isAdding = false;

  @override
  void dispose() {
    _universityIdCtrl.dispose();
    super.dispose();
  }

  bool get _alreadyInGroup {
    final uni = _foundStudent?.universityId;
    if (uni == null) return false;
    return widget.existingStudents.any((s) => s.universityId == uni);
  }

  Future<Profile?> _lookupStudent(String universityId) async {
    try {
      final row = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('universityId', universityId)
          .single();

      return Profile.fromJson(row);
    } catch (_) {
      return null;
    }
  }

  Future<void> _addStudentToGroup() async {
    final student = _foundStudent;
    if (student == null) return;
    if (_alreadyInGroup) return;

    setState(() => _isAdding = true);
    try {
      final groupRow = await Supabase.instance.client
          .from('groups')
          .select('student_data')
          .eq('id', widget.groupId)
          .single();

      final raw = groupRow['student_data'];
      final existing = <dynamic>[];
      if (raw is List) existing.addAll(raw);

      final existingUniversityIds = existing.map((e) {
        if (e is Map) return e['universityId']?.toString();
        return null;
      }).whereType<String>().toSet();

      if (existingUniversityIds.contains(student.universityId)) {
        return;
      }

      existing.add({
        'id': student.id,
        'universityId': student.universityId,
        'name': student.name,
        'email': student.email,
        'role': student.role.name,
      });

      await Supabase.instance.client
          .from('groups')
          .update({'student_data': existing})
          .eq('id', widget.groupId);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add student: $e'),
          backgroundColor: AppTheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final found = _foundStudent;

    return AlertDialog(
      backgroundColor: AppTheme.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Add Student to Group',
        style: TextStyle(color: AppTheme.textDark, fontWeight: FontWeight.w600),
      ),
      content: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Form(
                key: _formKey,
                child: TextFormField(
                  controller: _universityIdCtrl,
                  style: const TextStyle(color: AppTheme.textDark),
                  decoration: InputDecoration(
                    labelText: 'University ID',
                    labelStyle: const TextStyle(color: AppTheme.textMedium),
                    filled: true,
                    fillColor: AppTheme.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () => _universityIdCtrl.clear(),
                    ),
                  ),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return 'University ID is required';
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    final universityId = _universityIdCtrl.text.trim();
                    setState(() {
                      _lookedUp = true;
                      _lookupError = null;
                      _foundStudent = null;
                    });

                    final student = await _lookupStudent(universityId);
                    if (!mounted) return;

                    if (student == null) {
                      setState(() {
                        _foundStudent = null;
                        _lookupError = 'No student found for this University ID.';
                      });
                      return;
                    }

                    setState(() {
                      _foundStudent = student;
                      _lookupError = null;
                    });
                  },
                  icon: const Icon(Icons.search_rounded),
                  label: const Text(
                    'Check Student',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              if (_lookedUp && _lookupError != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.errorLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.error.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    _lookupError!,
                    style: const TextStyle(
                      color: AppTheme.error,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],

              if (found != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    border: Border.all(color: AppTheme.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          UserAvatar(
                            name: found.name,
                            role: found.role,
                            size: 44,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  found.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  found.email,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMedium,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'University ID: ${found.universityId}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          RoleBadge(found.role),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_alreadyInGroup)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.inputFill,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: const Text(
                            'This student is already in the group.',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textMedium,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isAdding ? null : () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: AppTheme.textMedium)),
        ),
        ElevatedButton(
          onPressed:
              (_isAdding || found == null || _alreadyInGroup) ? null : _addStudentToGroup,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: AppTheme.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isAdding
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.white,
                  ),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}
