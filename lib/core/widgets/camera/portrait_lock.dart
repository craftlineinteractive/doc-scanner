import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Keeps the app upright while at least one of these is shown.
class PortraitLock extends StatefulWidget {
  const PortraitLock({super.key, this.isOn = true, required this.child});

  final bool isOn;
  final Widget child;

  @override
  State<PortraitLock> createState() => _PortraitLockState();
}

class _PortraitLockState extends State<PortraitLock> {
  static int _count = 0;
  bool _holds = false;

  @override
  void initState() {
    super.initState();
    _set(widget.isOn);
  }

  @override
  void didUpdateWidget(PortraitLock old) {
    super.didUpdateWidget(old);
    _set(widget.isOn);
  }

  void _set(bool on) {
    if (on == _holds) return;
    _holds = on;
    final bool wasLocked = _count > 0;
    _count += on ? 1 : -1;
    if (wasLocked == _count > 0) return;
    unawaited(
      SystemChrome.setPreferredOrientations(
        on
            ? const <DeviceOrientation>[DeviceOrientation.portraitUp]
            : const <DeviceOrientation>[],
      ),
    );
  }

  @override
  void dispose() {
    _set(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
