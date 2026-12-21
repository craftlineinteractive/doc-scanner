/// Abstraction for querying available free bytes on device internal storage.
abstract class FreeSpaceSource {
  /// Returns available bytes on the volume hosting app internal storage, or
  /// `null` if unavailable on this platform or due to a non-fatal error.
  Future<int?> freeBytes();
}

/// Fallback [FreeSpaceSource] returning `null` (used on hosts/tests where
/// native storage telemetry is not wired).
class UnknownFreeSpace implements FreeSpaceSource {
  const UnknownFreeSpace();

  @override
  Future<int?> freeBytes() async => null;
}
