enum AutoLockTimeout { immediately, after1Minute, after5Minutes, after15Minutes }

extension AutoLockTimeoutMeta on AutoLockTimeout {
  String get label {
    switch (this) {
      case AutoLockTimeout.immediately:
        return 'Immediately';
      case AutoLockTimeout.after1Minute:
        return 'After 1 minute';
      case AutoLockTimeout.after5Minutes:
        return 'After 5 minutes';
      case AutoLockTimeout.after15Minutes:
        return 'After 15 minutes';
    }
  }

  Duration get threshold {
    switch (this) {
      case AutoLockTimeout.immediately:
        // 3s grace period avoids locking while OS pickers or system dialogs appear.
        return const Duration(seconds: 3);
      case AutoLockTimeout.after1Minute:
        return const Duration(minutes: 1);
      case AutoLockTimeout.after5Minutes:
        return const Duration(minutes: 5);
      case AutoLockTimeout.after15Minutes:
        return const Duration(minutes: 15);
    }
  }
}

/// Returns true when the app should lock on resume or cold start.
bool shouldLock({
  required AutoLockTimeout timeout,
  required DateTime? backgroundedAt,
  required DateTime now,
  bool firstLaunch = false,
}) {
  if (firstLaunch) return true;
  if (backgroundedAt == null) return false;
  return now.difference(backgroundedAt) >= timeout.threshold;
}
