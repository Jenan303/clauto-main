import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/shared/badge.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/profile.dart';
import '../../../providers/admin_users_provider.dart';

class AdminUserFormScreen extends ConsumerStatefulWidget {
  final Profile? profile;

  const AdminUserFormScreen({super.key, this.profile});

  bool get isEditing => profile != null;

  @override
  ConsumerState<AdminUserFormScreen> createState() =>
      _AdminUserFormScreenState();
}

class _AdminUserFormScreenState extends ConsumerState<AdminUserFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _uniIdCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _confirmCtrl;

  UserRole _role = UserRole.student;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  bool _changePassword = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _emailCtrl = TextEditingController(text: p?.email ?? '');
    _uniIdCtrl = TextEditingController(text: p?.universityId ?? '');
    _passwordCtrl = TextEditingController();
    _confirmCtrl = TextEditingController();
    _role = p?.role ?? UserRole.student;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _uniIdCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      if (widget.isEditing) {
        final updated = widget.profile!.copyWith(
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          universityId: _uniIdCtrl.text.trim(),
          role: _role,
        );
        await ref.read(adminUsersProvider.notifier).updateUser(updated);

        if (_changePassword && _passwordCtrl.text.isNotEmpty) {
          await ref
              .read(adminUsersProvider.notifier)
              .resetPassword(
                userId: widget.profile!.id,
                newPassword: _passwordCtrl.text,
              );
        }

        if (mounted) {
          _showSnack('User updated successfully', isError: false);
          Navigator.pop(context);
        }
      } else {
        await ref
            .read(adminUsersProvider.notifier)
            .createUser(
              name: _nameCtrl.text.trim(),
              email: _emailCtrl.text.trim(),
              password: _passwordCtrl.text,
              universityId: _uniIdCtrl.text.trim(),
              role: _role,
            );
        if (mounted) {
          _showSnack('User created successfully', isError: false);
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Error: $e', isError: true);
        print(e);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppTheme.error : AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppTheme.textDark,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isEditing ? 'Edit User' : 'New User',
          style: const TextStyle(
            color: AppTheme.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          // if (!_loading)
          //   TextButton(
          //     onPressed: _submit,
          //     child: Text(
          //       widget.isEditing ? 'Save' : 'Create',
          //       style: const TextStyle(
          //         color: AppTheme.primary,
          //         fontWeight: FontWeight.w700,
          //         fontSize: 16,
          //       ),
          //     ),
          //   ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: AppTheme.primary,
                  strokeWidth: 2,
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: UserAvatar(
                    key: ValueKey('${_nameCtrl.text}_$_role'),
                    name: _nameCtrl.text.isEmpty ? '?' : _nameCtrl.text,
                    role: _role,
                    size: 80,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Personal Information',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 24),

                    const _FormLabel(text: 'Full Name'),
                    const SizedBox(height: 8),
                    _FormField(
                      controller: _nameCtrl,
                      hint: 'e.g. Ahmed Al-Hassan',
                      icon: Icons.person_rounded,
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty)
                          return 'Name is required';
                        if (v.trim().length < 2) return 'Name is too short';
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    const _FormLabel(text: 'Email Address'),
                    const SizedBox(height: 8),
                    _FormField(
                      controller: _emailCtrl,
                      hint: 'user@pnu.edu.sa',
                      icon: Icons.email_rounded,
                      keyboardType: TextInputType.emailAddress,
                      readOnly: widget.isEditing,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty)
                          return 'Email is required';
                        if (!RegExp(
                          r'^[^@]+@[^@]+\.[^@]+$',
                        ).hasMatch(v.trim())) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    if (widget.isEditing)
                      const Padding(
                        padding: EdgeInsets.only(top: 8, left: 4),
                        child: Text(
                          'Email cannot be changed after account creation',
                          style: TextStyle(
                            color: AppTheme.textLight,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),

                    const _FormLabel(text: 'University ID'),
                    const SizedBox(height: 8),
                    _FormField(
                      controller: _uniIdCtrl,
                      hint: 'e.g. 441234567',
                      icon: Icons.badge_rounded,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'University ID is required';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account Role',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _RoleSelector(
                      selected: _role,
                      onChanged: (r) => setState(() => _role = r),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              if (!widget.isEditing)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Security',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 24),

                      const _FormLabel(text: 'Password'),
                      const SizedBox(height: 8),
                      _PasswordField(
                        controller: _passwordCtrl,
                        obscure: _obscurePass,
                        onToggle: () =>
                            setState(() => _obscurePass = !_obscurePass),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Password is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      const _FormLabel(text: 'Confirm Password'),
                      const SizedBox(height: 8),
                      _PasswordField(
                        controller: _confirmCtrl,
                        obscure: _obscureConfirm,
                        onToggle: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                        validator: (v) {
                          if (v != _passwordCtrl.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      _PasswordStrengthBar(password: _passwordCtrl.text),
                    ],
                  ),
                ),

              if (widget.isEditing)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Security',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Change Password',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDark,
                          ),
                        ),
                        subtitle: const Text(
                          'Update the login password for this account',
                          style: TextStyle(
                            color: AppTheme.textMedium,
                            fontSize: 13,
                          ),
                        ),
                        activeTrackColor: AppTheme.primary,
                        value: _changePassword,
                        onChanged: (v) => setState(() => _changePassword = v),
                      ),
                      if (_changePassword) ...[
                        const SizedBox(height: 24),
                        const _FormLabel(text: 'New Password'),
                        const SizedBox(height: 8),
                        _PasswordField(
                          controller: _passwordCtrl,
                          obscure: _obscurePass,
                          onToggle: () =>
                              setState(() => _obscurePass = !_obscurePass),
                          validator: (v) {
                            if (!_changePassword) {
                              return null;
                            }
                            if (v == null || v.isEmpty) {
                              return 'Required';
                            }
                            if (v.length < 8) {
                              return 'At least 8 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        const _FormLabel(text: 'Confirm New Password'),
                        const SizedBox(height: 8),
                        _PasswordField(
                          controller: _confirmCtrl,
                          obscure: _obscureConfirm,
                          onToggle: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                          validator: (v) {
                            if (!_changePassword) return null;
                            if (v != _passwordCtrl.text)
                              return 'Passwords do not match';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _PasswordStrengthBar(password: _passwordCtrl.text),
                      ],
                    ],
                  ),
                ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: AppTheme.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          widget.isEditing ? 'Save Changes' : 'Create Account',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  final String text;

  const _FormLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.textDark,
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final IconData icon;
  final TextEditingController controller;
  final String? hint;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final bool readOnly;

  const _FormField({
    required this.icon,
    required this.controller,
    this.hint,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.onChanged,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      onChanged: onChanged,
      style: TextStyle(
        color: readOnly ? AppTheme.textMedium : AppTheme.textDark,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppTheme.textLight),
        prefixIcon: Icon(icon, color: AppTheme.textMedium, size: 20),
        filled: true,
        fillColor: AppTheme.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: validator,
    );
  }
}

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggle;
  final String? Function(String?)? validator;

  const _PasswordField({
    required this.controller,
    required this.obscure,
    required this.onToggle,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: AppTheme.textDark, fontSize: 14),
      decoration: InputDecoration(
        hintText: '••••••••',
        hintStyle: const TextStyle(color: AppTheme.textLight),
        prefixIcon: const Icon(
          Icons.lock_outline_rounded,
          color: AppTheme.textMedium,
          size: 20,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
            color: AppTheme.textMedium,
            size: 20,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: AppTheme.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: validator,
    );
  }
}

class _RoleSelector extends StatelessWidget {
  final UserRole selected;
  final ValueChanged<UserRole> onChanged;

  const _RoleSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: UserRole.values.map((role) {
        final isSelected = role == selected;
        final color = _roleColor(role);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: role != UserRole.values.last ? 16 : 0,
            ),
            child: GestureDetector(
              onTap: () => onChanged(role),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withValues(alpha: 0.1)
                      : AppTheme.inputFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? color : Colors.transparent,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(role.icon, style: const TextStyle(fontSize: 24)),
                    const SizedBox(height: 8),
                    Text(
                      role.displayName,
                      style: TextStyle(
                        color: isSelected ? color : AppTheme.textMedium,
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Color _roleColor(UserRole r) {
    switch (r) {
      case UserRole.student:
        return AppTheme.roleStudent;
      case UserRole.instructor:
        return AppTheme.roleInstructor;
      case UserRole.admin:
        return AppTheme.roleAdmin;
    }
  }
}

class _PasswordStrengthBar extends StatelessWidget {
  final String password;

  const _PasswordStrengthBar({required this.password});

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    final strength = _strength(password);
    final color = [
      AppTheme.error,
      AppTheme.warning,
      AppTheme.success,
    ][strength.clamp(0, 2)];
    final label = ['Weak', 'Fair', 'Strong'][strength.clamp(0, 2)];

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (strength + 1) / 3,
              backgroundColor: AppTheme.border,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 4,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  int _strength(String p) {
    int score = 0;
    if (p.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[0-9]').hasMatch(p)) score++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(p) && p.length >= 12)
      score++;
    return score - 1;
  }
}
