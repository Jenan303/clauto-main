import 'package:flutter/cupertino.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset('assets/logo.png');
  }
}

class AppFullLogo extends StatelessWidget {
  const AppFullLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset('assets/full_logo.png');
  }
}
