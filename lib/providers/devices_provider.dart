import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final devicesStreamProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      return Supabase.instance.client
          .from('rooms')
          .stream(primaryKey: ['id'])
          .order('id', ascending: true);
    });
