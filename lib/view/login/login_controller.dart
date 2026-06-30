import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/shared/navigator.dart';
import '../../core/shared/scafold_message.dart';
import '../../models/profile.dart';
import '../../providers/all_app_provider.dart';
import '../../providers/profile.dart';

class LoginController {
  final base = Supabase.instance.client;

  User? get currentUser => base.auth.currentUser;

  Future init(Profile profile) async {}

  Future<void> login(
    String universityId,
    String password,
    WidgetRef ref,
    BuildContext ctx,
  ) async {
    try {
      final user = await fetchUser(universityId, password);
      final Profile profile = await fetchProfile(user?.id);
      globalContainer.read(profileProvider.notifier).setProfile(profile);
      await init(profile);
      navigateToHome(profile.role);
      showMessage('Login successful', Colors.green);
    } catch (e) {
      print('Login error: $e');
      showMessage('Login failed', Colors.red);
    }
  }

  Future<void> checkLoginStatus() async {
    if (currentUser == null) {
      await Future.delayed(Duration(seconds: 2));
      NavigationService.navigateTo('/login');
    } else {
      final Profile profile = await fetchProfile(currentUser!.id);
      globalContainer.read(profileProvider.notifier).setProfile(profile);
      await init(profile);
      navigateToHome(profile.role);
    }
  }

  Future<void> navigateToHome(UserRole role) async {
    if (role == UserRole.admin) {
      NavigationService.navigateTo('/admin');
    } else if (role == UserRole.instructor) {
      NavigationService.navigateTo('/instructor');
    } else {
      NavigationService.navigateTo('/student');
    }
  }

  Future<Profile> fetchProfile(String? id) async {
    if (id == null) {
      throw 'User not found';
    }
    final respond = await base.from('profiles').select().eq('id', id).single();
    return Profile.fromJson(respond);
  }

  Future<User?> fetchUser(String universityId, String password) async {
    final email = await fetchUserEmail(universityId);
    if (email == null) {
      throw 'User not found';
    }
    print('Email: $email');
    final response = await base.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final user = response.user;
    print('User: $user');
    return user;
  }

  Future<String?> fetchUserEmail(String universityId) async {
    final row = await base
        .from('profiles')
        .select('email')
        .eq('universityId', universityId)
        .single();
    return row['email'];
  }
}
