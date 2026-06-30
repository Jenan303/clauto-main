import 'package:flutter/material.dart';

final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

void showMessage(String text, Color color) {
  messengerKey.currentState?.showSnackBar(
    SnackBar(content: Text(text), backgroundColor: color),
  );
}
