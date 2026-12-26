import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../stubs/stub_action.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/primary_button.dart';
import '../buttons/text_action_button.dart';

enum AppPermissionType { camera, photos }

/// Full-page or panel view shown when camera or photo permission is denied.
class PermissionDeniedView extends StatelessWidget {
  const PermissionDeniedView({
    super.key,
    required this.permission,
    this.permanentlyDenied = false,
    this.onAllowPressed,
    this.onOpenSettings,
    this.onImportGallery,
  });

  final AppPermissionType permission;
  final bool permanentlyDenied;
  final VoidCallback? onAllowPressed;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onImportGallery;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final bool isCamera = permission == AppPermissionType.camera;
    final String title = isCamera
        ? 'Camera access is off'
        : 'Photo access is off';
    final String body = isCamera
        ? (permanentlyDenied
              ? 'Doc Scanner needs the camera to scan documents. You can allow it in Settings.'
              : 'Doc Scanner needs the camera to scan documents. Tap Allow camera to turn it on.')
        : 'Doc Scanner needs photo access to import images.';
    final String primaryLabel = permanentlyDenied
        ? 'Open Settings'
        : (isCamera ? 'Allow camera' : 'Allow photos');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: docColors.destructiveTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isCamera
                    ? Symbols.no_photography_rounded
                    : Symbols.photo_library_rounded,
                size: 40,
                color: docColors.destructive,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: AppTypography.headlineMd.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              body,
              style: AppTypography.bodyMd.copyWith(color: context.mutedText),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: 220,
              child: PrimaryButton(
                label: primaryLabel,
                onPressed: permanentlyDenied
                    ? (onOpenSettings ??
                          () => showStubNotice(
                            context,
                            StubKind.openSettings,
                            'Opening Settings',
                            preview: true,
                          ))
                    : onAllowPressed,
              ),
            ),
            if (isCamera && onImportGallery != null) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              TextActionButton(
                label: 'Import from gallery instead',
                onPressed: onImportGallery,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
