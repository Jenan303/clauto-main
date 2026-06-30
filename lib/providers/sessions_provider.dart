import 'package:clauto/providers/profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final mySessionsProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      final profile = ref.watch(profileProvider);
      if (profile == null) return Stream.value([]);

      return Supabase.instance.client
          .from('sessions')
          .stream(primaryKey: ['id'])
          .eq('instructorId', profile.id)
          .order('date', ascending: false);
    });
