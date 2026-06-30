import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/instructor_group.dart';
import 'profile.dart';

final instructorGroupsProvider =
    StreamProvider.autoDispose<List<InstructorGroup>>((ref) {
  final profile = ref.watch(profileProvider);
  if (profile == null) return Stream.value([]);

  return Supabase.instance.client
      .from('groups')
      .stream(primaryKey: ['id'])
      .eq('userId', profile.id)
      .order('created_at', ascending: false)
      .map((rows) {
    return rows.map(InstructorGroup.fromRow).toList();
  });
});
