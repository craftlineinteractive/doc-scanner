/// Output metadata produced by a simulated PDF tool operation.
class ToolResult {
  const ToolResult({
    required this.title,
    required this.fileNames,
    required this.sizeLabel,
    required this.pageCount,
    this.locationLabel = 'Downloads / Doc Scanner',
    this.extraLine,
  });

  final String title;
  final List<String> fileNames;
  final String sizeLabel;
  final int pageCount;
  final String locationLabel;
  final String? extraLine;
}

/// Sealed state for simulated PDF tool job execution.
sealed class ToolJobState {
  const ToolJobState();
}

class ToolJobIdle extends ToolJobState {
  const ToolJobIdle();
}

class ToolJobRunning extends ToolJobState {
  const ToolJobRunning({required this.progress, required this.label});

  final double progress;
  final String label;
}

class ToolJobSuccess extends ToolJobState {
  const ToolJobSuccess({required this.result});

  final ToolResult result;
}

class ToolJobFailed extends ToolJobState {
  const ToolJobFailed({required this.reason});

  final String reason;
}

class ToolJobCancelled extends ToolJobState {
  const ToolJobCancelled();
}
