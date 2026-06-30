import 'package:flutter_riverpod/legacy.dart';

// Define a StateProvider for an int value
final screenIndexProvider = StateProvider<int>((ref) {
  return 0; // initial value
});