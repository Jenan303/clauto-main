import 'package:flutter/material.dart';
import '../../models/profile.dart';
import '../theme/app_theme.dart';

class RoleBadge extends StatelessWidget {
  final UserRole role;

  const RoleBadge(this.role, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = _color(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(role.icon, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 5),
          Text(
            role.displayName,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Color _color(UserRole r) {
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

// ---------------------------------------------------------------------------
// Avatar Widget
// ---------------------------------------------------------------------------
class UserAvatar extends StatelessWidget {
  final String name;
  final UserRole role;
  final double size;

  const UserAvatar({
    super.key,
    required this.name,
    required this.role,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    final color = _roleColor(role);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
        ),
      ),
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
