import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/shared/app_logo.dart';
import '../../core/shared/fields.dart';
import '../../core/theme/app_theme.dart';
import 'login_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _universityIdController = TextEditingController();
  final _passwordController = TextEditingController();
  LoginController ctrl = LoginController();
  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          decoration: BoxDecoration(
            color: AppTheme.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: isLoading
              ? Center(child: const CircularProgressIndicator())
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Title
                    SizedBox(
                      height: 100,
                        child: AppFullLogo()),
                    const SizedBox(height: 6),
                    const Text(
                      'Login',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.textMedium,
                      ),
                    ),
                    const SizedBox(height: 36),
                    // University ID
                    const MyFieldLabel(text: 'University ID'),
                    const SizedBox(height: 8),
                    MyInputField(
                      controller: _universityIdController,
                      hint: 'Enter your university ID',
                    ),
                    const SizedBox(height: 20),
                    // Password
                    const MyFieldLabel(text: 'Password'),
                    const SizedBox(height: 8),
                    MyInputField(
                      controller: _passwordController,
                      hint: 'Enter your password',
                      obscureText: true,
                    ),
                    const SizedBox(height: 28),
                    // Login button
                    Consumer(
                      builder: (context, ref, child) {
                        return ElevatedButton(
                          onPressed: () async {
                            setState(() {
                              isLoading = true;
                            });
                            await ctrl.login(
                              _universityIdController.text.trim(),
                              _passwordController.text.trim(),
                              ref,
                              context,
                            );
                            setState(() {
                              isLoading = false;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: AppTheme.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 28),
                    // Footer
                    const Text(
                      'Qassim University – Smart Classroom System',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.textLight),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _universityIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
