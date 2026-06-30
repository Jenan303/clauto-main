import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/notification.dart';
import '../../../providers/notifications_provider.dart';
import '../../../providers/profile.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  Future<void> _clearAll() async {
    final profile = ref.read(profileProvider);
    if (profile == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.white,
          title: const Text('Clear All Notifications', style: TextStyle(color: AppTheme.textDark)),
          content: const Text('Are you sure you want to delete all notifications?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textMedium)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.danger, 
                foregroundColor: AppTheme.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Clear All'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await NotificationService.deleteAll(profile.id);
      ref.invalidate(notificationsStreamProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All notifications cleared')));
      }
    }
  }

  Future<void> _deleteSingle(String id) async {
     await NotificationService.deleteNotification(id);
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsStreamProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text(
                    'Notifications',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  notificationsAsync.maybeWhen(
                    data: (list) {
                      final newCount = list.where((n) => n.isNew).length;
                      if (newCount == 0) return const SizedBox.shrink();
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$newCount New',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.white,
                          ),
                        ),
                      );
                    },
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
              notificationsAsync.maybeWhen(
                data: (list) {
                  if (list.isEmpty) return const SizedBox.shrink();
                  return TextButton.icon(
                    onPressed: _clearAll,
                    icon: const Icon(Icons.clear_all, size: 20),
                    label: const Text('Clear All'),
                    style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                  );
                },
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 24),
          notificationsAsync.when(
             data: (notifications) {
                if (notifications.isEmpty) {
                   return const Center(
                      child: Padding(
                         padding: EdgeInsets.only(top: 40),
                         child: Text('No notifications right now.', style: TextStyle(color: AppTheme.textMedium)),
                      ),
                   );
                }
                return Column(
                   children: notifications.map((n) {
                      return Dismissible(
                        key: Key(n.id.toString()),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) {
                          _deleteSingle(n.id);
                        },
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                             color: AppTheme.danger,
                             borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.delete, color: AppTheme.white),
                        ),
                        child: _NotificationCard(
                          notification: n,
                          onDelete: () => _deleteSingle(n.id),
                        ),
                      );
                   }).toList(),
                );
             },
             loading: () => const Center(child: CircularProgressIndicator()),
             error: (err, st) => Text('Error loading notifications: $err', style: const TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onDelete;

  const _NotificationCard({required this.notification, required this.onDelete});

  Color get _borderColor {
    switch (notification.type) {
      case NotificationType.success: return AppTheme.success.withOpacity(0.4);
      case NotificationType.info: return AppTheme.primary.withOpacity(0.4);
      case NotificationType.error: return AppTheme.error.withOpacity(0.4);
    }
  }

  Color get _bgColor {
    switch (notification.type) {
      case NotificationType.success: return AppTheme.successLight;
      case NotificationType.info: return AppTheme.primaryLight;
      case NotificationType.error: return AppTheme.errorLight;
    }
  }

  IconData get _icon {
    switch (notification.type) {
      case NotificationType.success: return Icons.check_circle_outline;
      case NotificationType.info: return Icons.info_outline;
      case NotificationType.error: return Icons.error_outline;
    }
  }

  Color get _iconColor {
    switch (notification.type) {
      case NotificationType.success: return AppTheme.success;
      case NotificationType.info: return AppTheme.primary;
      case NotificationType.error: return AppTheme.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_icon, color: _iconColor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    notification.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                if (notification.isNew)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'New',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.white,
                      ),
                    ),
                  ),
                GestureDetector(
                   onTap: onDelete,
                   child: const Icon(Icons.close, size: 18, color: AppTheme.textMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              notification.message,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textMedium,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 13,
                  color: AppTheme.textLight,
                ),
                const SizedBox(width: 4),
                Text(
                  notification.timeAgo,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textLight,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
