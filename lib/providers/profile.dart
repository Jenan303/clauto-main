import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/profile.dart';

class ProfileNotifier extends Notifier<Profile?> {
  @override
  Profile? build() => null;

  void setProfile(Profile profile) {
    state = profile;
  }

  void clear() => state = null;
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final profileProvider = NotifierProvider<ProfileNotifier, Profile?>(
  ProfileNotifier.new,
);

final profileRoleProvider = Provider<UserRole?>(
  (ref) => ref.watch(profileProvider)?.role,
);

final isLoggedInProvider = Provider<bool>(
  (ref) => ref.watch(profileProvider) != null,
);
