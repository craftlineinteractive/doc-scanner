import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../app/routes.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../folders/presentation/sheets/new_folder_sheet.dart';
import '../../../home/presentation/sheets/add_document_sheet.dart';
import '../../application/guide_provider.dart';
import '../../domain/guide_rules.dart';

/// Shows one thing the app can do. A tap opens it, the cross closes the card
/// for good.
class HomeFeatureCard extends ConsumerWidget {
  const HomeFeatureCard({super.key, required this.card});

  final HomeCard card;

  void _open(BuildContext context) {
    switch (card) {
      case HomeCard.idCard:
        context.push('${AppRoutes.camera}?mode=idCard');
      case HomeCard.book:
        context.push('${AppRoutes.camera}?mode=book');
      case HomeCard.signature:
        context.push('${AppRoutes.camera}?mode=signature');
      case HomeCard.importFiles:
        AddDocumentSheet.show(context);
      case HomeCard.folders:
        NewFolderSheet.show(context);
      case HomeCard.tags:
        context.push(AppRoutes.manageTags);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (IconData icon, String title, String text) = switch (card) {
      HomeCard.idCard => (
        Symbols.badge_rounded,
        'Scan an ID card',
        'Front and back together on one page',
      ),
      HomeCard.book => (
        Symbols.menu_book_rounded,
        'Scan an open book',
        'Both pages are separated for you',
      ),
      HomeCard.signature => (
        Symbols.signature_rounded,
        'Cut out your signature',
        'Sign on paper and get a clear picture of it',
      ),
      HomeCard.importFiles => (
        Symbols.add_photo_alternate_rounded,
        'Import photos and PDFs',
        'Add what is already on your phone',
      ),
      HomeCard.folders => (
        Symbols.create_new_folder_rounded,
        'Keep things together',
        'Make folders, and folders inside folders',
      ),
      HomeCard.tags => (
        Symbols.label_rounded,
        'Give documents tags',
        'Find everything that belongs together',
      ),
    };
    return InfoBanner(
      title: title,
      subtitle: text,
      icon: Icon(icon),
      onTap: () => _open(context),
      trailingChip: IconCircleButton(
        icon: const Icon(Symbols.close_rounded),
        size: 36,
        tooltip: 'Close',
        onPressed: () => ref.read(guideProvider.notifier).markDone(card),
      ),
    );
  }
}
