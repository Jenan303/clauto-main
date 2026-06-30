import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/shared/app_logo.dart';
import '../../core/theme/app_theme.dart';
import '../login/login_controller.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  LoginController ctrl = LoginController();

  @override
  void initState() {
    super.initState();
    ctrl.checkLoginStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppTheme.primary, Color(0xFF4C4FB2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child:
            Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    /// Logo Circle
                    Container(
                      padding: const EdgeInsets.all(30),
                      height: 300,
                      width:300,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: AppFullLogo(),
                    ),
                    // const SizedBox(height: 30),
                    // const Text(
                    //   "CLAuto",
                    //   style: TextStyle(
                    //     color: Colors.white,
                    //     fontSize: 30,
                    //     fontWeight: FontWeight.bold,
                    //     letterSpacing: 3,
                    //   ),
                    // ),
                  ],
                )
                .animate()
                .slideY(
                  duration: Duration(seconds: 1),
                  begin: 0.2,
                  end: 0,
                  curve: Curves.easeInOut,
                )
                .fadeIn(duration: Duration(seconds: 2)),
      ),
    );
  }
}
