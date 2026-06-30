import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';

class UsersFilter {
  final String query;
  final UserRole? roleFilter;

  const UsersFilter({this.query = '', this.roleFilter});

  UsersFilter copyWith({
    String? query,
    UserRole? roleFilter,
    bool clearRole = false,
  }) {
    return UsersFilter(
      query: query ?? this.query,
      roleFilter: clearRole ? null : (roleFilter ?? this.roleFilter),
    );
  }
}

final usersFilterProvider = StateProvider<UsersFilter>(
  (ref) => const UsersFilter(),
);

class AdminUsersNotifier extends AsyncNotifier<List<Profile>> {
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<List<Profile>> build() async {
    return _fetchAll();
  }

  Future<List<Profile>> _fetchAll() async {
    final response = await _client
        .from('profiles')
        .select()
        .order('created_at', ascending: false);
    return (response as List).map((e) => Profile.fromJson(e)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchAll);
  }

  // ── Search ──────────────────────────────────────────────────────────────
  List<Profile> filtered(List<Profile> all, UsersFilter filter) {
    var list = all;

    if (filter.roleFilter != null) {
      list = list.where((p) => p.role == filter.roleFilter).toList();
    }

    if (filter.query.trim().isNotEmpty) {
      final q = filter.query.toLowerCase();
      list = list
          .where(
            (p) =>
                p.name.toLowerCase().contains(q) ||
                p.email.toLowerCase().contains(q) ||
                p.universityId.toLowerCase().contains(q),
          )
          .toList();
    }

    return list;
  }

  // ── Create ───────────────────────────────────────────────────────────────
  Future<void> createUser({
    required String name,
    required String email,
    required String password,
    required String universityId,
    required UserRole role,
  }) async {
    final response = await _client.functions.invoke(
      'admin-create-user',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'universityId': universityId.trim(),
        'role': role.name,
      },
    );

    if (response.status != 200) {
      final message = (response.data is Map<String, dynamic>)
          ? (response.data['error']?.toString() ?? 'Failed to create user')
          : 'Failed to create user';
      throw Exception(message);
    }

    await refresh();
  }

  Future<void> updateUser(Profile profile) async {
    await _client
        .from('profiles')
        .update(profile.toSupabaseJson())
        .eq('id', profile.id);
    await refresh();
  }

  // ── Reset password ───────────────────────────────────────────────────────
  Future<void> resetPassword({
    required String userId,
    required String newPassword,
  }) async {
    await _client.auth.admin.updateUserById(
      userId,
      attributes: AdminUserAttributes(password: newPassword),
    );
  }

  // ── Delete ───────────────────────────────────────────────────────────────
  Future<void> deleteUser(String userId) async {

    final session = _client.auth.currentSession;

    final response = await _client.functions.invoke(
      'admin-delete-user',
      body: {'userId': userId},
      headers: {
        'Authorization': 'Bearer ${session?.accessToken}',
      },
    );
    print(response);

    if (response.status != 200) {
      final message = (response.data is Map<String, dynamic>)
          ? (response.data['error']?.toString() ?? 'Failed to delete user')
          : 'Failed to delete user';
      throw Exception(message);
    }

    state = AsyncData(state.value?.where((p) => p.id != userId).toList() ?? []);
  }
}

final adminUsersProvider =
    AsyncNotifierProvider<AdminUsersNotifier, List<Profile>>(
      AdminUsersNotifier.new,
    );

// Derived filtered list
final filteredUsersProvider = Provider<AsyncValue<List<Profile>>>((ref) {
  final filter = ref.watch(usersFilterProvider);
  return ref
      .watch(adminUsersProvider)
      .whenData(
        (all) => ref.read(adminUsersProvider.notifier).filtered(all, filter),
      );
});
