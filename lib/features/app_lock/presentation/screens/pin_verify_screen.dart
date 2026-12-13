import 'package:flutter/material.dart';
import 'lock_screen.dart';

/// Route screen verifying the user's current PIN before turning off or changing PIN.
class PinVerifyScreen extends StatelessWidget {
  const PinVerifyScreen({super.key, this.purpose});

  final String? purpose;

  @override
  Widget build(BuildContext context) {
    return const LockScreen(mode: LockScreenMode.verifyCurrent);
  }
}
