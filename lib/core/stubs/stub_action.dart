import 'package:flutter/widgets.dart';
import '../widgets/feedback/app_snackbar.dart';

/// Categorises simulated / unimplemented OS, network, and native actions.
enum StubKind {
  share,
  print,
  openLink,
  openEmail,
  openStore,
  openSettings,
  filePicker,
  galleryPicker,
  clipboard,
  billing,
  googleSignIn,
  nativeFeature,
  permissionPrompt,
  other,
}

/// Stub kinds reserved for actions handled via dedicated UI/mock flows
/// (e.g. "Copied to Clipboard!" toasts, mock permission dialogs, etc.)
/// rather than a `"coming later"` notice.
const Set<StubKind> kReservedStubKinds = <StubKind>{
  StubKind.clipboard,
  StubKind.permissionPrompt,
  StubKind.other,
};

/// Shows a consistent snackbar notice for a stubbed [StubKind] action.
///
/// Preserves the exact wording `"<label> is coming later"` (or `"are coming later"`
/// when [plural] is true, and `"<label> is not available in the UI preview"`
/// when [preview] is true).
void showStubNotice(
  BuildContext context,
  StubKind kind,
  String label, {
  bool preview = false,
  bool plural = false,
}) {
  final String verb = plural ? 'are' : 'is';
  final String message = preview
      ? '$label $verb not available in the UI preview'
      : '$label $verb coming later';
  showAppSnackbar(context: context, message: message);
}
