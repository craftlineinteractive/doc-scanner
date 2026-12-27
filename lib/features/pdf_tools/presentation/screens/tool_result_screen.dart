import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/widgets/feedback/tool_result_view.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/tool_job_controller.dart';
import '../../domain/tool_job.dart';

/// Confirmation screen shown after a simulated PDF tool operation succeeds.
class ToolResultScreen extends ConsumerWidget {
  const ToolResultScreen({
    super.key,
    required this.result,
    this.screenTitle = 'PDF Tools',
    this.onOpen,
    this.onShare,
  });

  final ToolResult result;
  final String screenTitle;
  final VoidCallback? onOpen;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        title: screenTitle,
        onBack: () {
          ref.read(toolJobControllerProvider.notifier).reset();
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else if (GoRouter.maybeOf(context)?.canPop() == true) {
            context.pop();
          } else {
            GoRouter.maybeOf(context)?.go(AppRoutes.home);
          }
        },
      ),
      body: ToolResultView(
        heading: result.title,
        fileNames: result.fileNames,
        sizeLabel: result.sizeLabel,
        pageCount: result.pageCount,
        locationLabel: result.locationLabel,
        extraLine: result.extraLine,
        onOpen: onOpen,
        onShare: onShare,
        onBackToHome: () {
          ref.read(toolJobControllerProvider.notifier).reset();
          context.go(AppRoutes.home);
        },
      ),
    );
  }
}
