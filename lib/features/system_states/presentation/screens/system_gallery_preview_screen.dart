import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/dialogs/low_storage_dialog.dart';
import '../../../../core/widgets/feedback/app_error_view.dart';
import '../../../../core/widgets/feedback/no_internet_view.dart';
import '../../../../core/widgets/feedback/skeletons.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../app_lock/presentation/sheets/forgot_pin_sheet.dart';
import '../../../drawer/application/drawer_providers.dart';
import '../../../home/application/library_store.dart';
import '../../../home/presentation/sheets/document_options_sheet.dart';

/// Gallery host for standalone M18 system states, skeletons, and lock dialogs.
class SystemGalleryPreviewScreen extends ConsumerStatefulWidget {
  const SystemGalleryPreviewScreen({
    super.key,
    required this.preview,
    this.state,
  });

  final String preview;
  final String? state;

  @override
  ConsumerState<SystemGalleryPreviewScreen> createState() =>
      _SystemGalleryPreviewScreenState();
}

class _SystemGalleryPreviewScreenState
    extends ConsumerState<SystemGalleryPreviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openOverlay());
  }

  Future<void> _openOverlay() async {
    if (!mounted) return;
    switch (widget.preview) {
      case 'lowStorage':
        await LowStorageDialog.show(context, shortfall: 120);
        break;
      case 'forgotSignedIn':
        ref.read(drawerUserProvider.notifier).signIn();
        await ForgotPinSheet.show(context);
        break;
      case 'forgotSignedOut':
        ref.read(drawerUserProvider.notifier).signOut();
        await ForgotPinSheet.show(context);
        break;
      case 'setAppLockDialog':
        await ConfirmDialog.show(
          context: context,
          title: 'Set up app lock first',
          message: 'Locked documents need a PIN to open.',
          confirmLabel: 'Set up',
          isDestructive: false,
          cancelLabel: 'Cancel',
        );
        break;
      case 'unlockDocOptions':
        final ScanDocument lockedDoc = ref
            .read(libraryStoreProvider)
            .documents
            .firstWhere(
              (ScanDocument d) => d.isLocked,
              orElse: () => ref.read(libraryStoreProvider).documents.first,
            );
        await DocumentOptionsSheet.show(
          context,
          document: lockedDoc.copyWith(isLocked: true),
        );
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (widget.preview) {
      'noInternet' => NoInternetView(onRetry: () async {}),
      'error' when widget.state == 'storageFullFailure' =>
        AppErrorView.fromFailure(
          const AppFailure.storageFull(),
          onRetry: () {},
        ),
      'error' => AppErrorView(errorCode: 'ERR_SYNC_503', onRetry: () {}),
      'docListSkeleton' => const DocumentListSkeleton(),
      'pageGridSkeleton' => const PageGridSkeleton(),
      _ => const Center(child: Text('Preview')),
    };
    final String title = switch (widget.preview) {
      'noInternet' => 'Backup and Sync',
      'error' => 'Doc Scanner',
      'docListSkeleton' => 'Documents',
      'pageGridSkeleton' => 'Page Manager',
      _ => 'Doc Scanner',
    };
    return Scaffold(
      appBar: BackTitleBar(title: title),
      body: body,
    );
  }
}
