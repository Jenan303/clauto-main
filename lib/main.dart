import 'package:clauto/providers/all_app_provider.dart';
import 'package:clauto/view/admin/widgets/adminLayout.dart';
import 'package:clauto/view/instructor/widgets/main_scaffold.dart';
import 'package:clauto/view/login/login_screen.dart';
import 'package:clauto/view/splash/splash_screen.dart';
import 'package:clauto/view/student/student_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/shared/navigator.dart';
import 'core/shared/scafold_message.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://vldunryzvdjkksibwuzc.supabase.co',
    anonKey: 'sb_publishable_RRpAY6esV2Xmz0qY-uIigw_pbVVgNBu',
  );

  runApp(
    UncontrolledProviderScope(
      container: globalContainer,
      child: const ClautoApp(),
    ),
  );
}

class ClautoApp extends StatelessWidget {
  const ClautoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clauto',
      scaffoldMessengerKey: messengerKey,
      navigatorKey: NavigationService.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      initialRoute: '/',
      routes: {
        '/': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/admin': (context) => const AdminLayout(),
        '/instructor': (context) => const MainScaffold(),
        '/student': (context) => const StudentHomeScreen(),
      },
    );
  }
}
