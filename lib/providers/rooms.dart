import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final allRoomsMapProvider = StreamProvider.autoDispose<Map<String, String>>((
    ref,
    ) {
  return Supabase.instance.client.from('rooms').stream(primaryKey: ['id']).map((
      list,
      ) {
    return {
      for (var r in list)
        r['id'].toString(): r['name']?.toString() ?? 'Unknown Room',
    };
  });
});

// Provider for a specific room's relay state
final roomRelayStateProvider = StreamProvider.autoDispose.family<bool, String>(
  (ref, roomId) {
    return Supabase.instance.client
        .from('rooms')
        .stream(primaryKey: ['id'])
        .eq('id', roomId)
        .map((list) {
      if (list.isEmpty) return false;
      return list.first['relay_state'] as bool? ?? false;
    });
  },
);

// Toggle relay state for a room
Future<void> toggleRoomRelay(String roomId, bool newState) async {
  await Supabase.instance.client
      .from('rooms')
      .update({'relay_state': newState})
      .eq('id', roomId);
}