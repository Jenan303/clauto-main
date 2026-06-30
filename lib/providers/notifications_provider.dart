import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification.dart';
import 'profile.dart';

final notificationsStreamProvider = StreamProvider.autoDispose<List<AppNotification>>((ref) {
  final profile = ref.watch(profileProvider);
  if (profile == null) return Stream.value([]);

  return Supabase.instance.client
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('userId', profile.id)
      .order('created_at', ascending: false)
      .map((list) => list.map((json) => AppNotification.fromJson(json)).toList());
});

class NotificationService {
  static Future<void> pushNotification({
    required String userId,
    required String title,
    required String body,
    NotificationType type = NotificationType.info,
  }) async {
    try {
      await Supabase.instance.client.from('notifications').insert({
        'userId': userId,
        'title': title,
        'body': body,
        'type': type.name,
      });
    } catch (e) {
      // Intentionally swallow errors or log them quietly
      print('Failed to push notification: $e');
    }
  }

  static Future<void> deleteNotification(String id) async {
    await Supabase.instance.client.from('notifications').delete().eq('id', id);
  }

  static Future<void> deleteAll(String userId) async {
    await Supabase.instance.client.from('notifications').delete().eq('userId', userId);
  }
}
