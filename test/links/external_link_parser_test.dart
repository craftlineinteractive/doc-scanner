import 'dart:math';

import 'package:docscanner/app/links/external_link.dart';
import 'package:docscanner/app/links/external_link_parser.dart';
import 'package:docscanner/app/links/external_link_policy.dart';
import 'package:docscanner/app/route_registry.dart';
import 'package:docscanner/app/routes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Expected result of opening each registered route from another app, written
/// out by hand so that a change to the allowlist needs a second decision here.
const Map<String, String> _expected = <String, String>{
  'splash': 'notAllowed',
  'onboarding': 'notAllowed',
  'permissions': 'notAllowed',
  'signIn': 'notAllowed',
  'search': AppRoutes.search,
  'home': 'home',
  'homeEmpty': 'notAllowed',
  'folderDetail': 'folder',
  'favourites': AppRoutes.favourites,
  'allDocuments': AppRoutes.allDocuments,
  'manageTags': AppRoutes.manageTags,
  'camera': 'notAllowed',
  'adjust': 'notAllowed',
  'adjustShort': 'notAllowed',
  'reviewScan': 'notAllowed',
  'reviewScanShort': 'notAllowed',
  'arrangePages': 'notAllowed',
  'arrangePagesShort': 'notAllowed',
  'postScanViewer': 'notAllowed',
  'savedViewer': 'document',
  'pageManager': 'document',
  'pageManagerShort': 'document',
  'pdfViewer': AppRoutes.pdfToolsHub,
  'ocrResult': 'notAllowed',
  'ocrLanguages': AppRoutes.ocrLanguages,
  'signatures': AppRoutes.signatures,
  'signPlacement': 'notAllowed',
  'annotate': 'notAllowed',
  'watermark': 'notAllowed',
  'pdfToolsHub': AppRoutes.pdfToolsHub,
  'mergePdf': AppRoutes.pdfToolsHub,
  'splitPdf': AppRoutes.pdfToolsHub,
  'compressPdf': AppRoutes.pdfToolsHub,
  'pdfPageSize': AppRoutes.pdfToolsHub,
  'pdfPages': AppRoutes.pdfToolsHub,
  'imagesToPdf': AppRoutes.pdfToolsHub,
  'textToPdf': AppRoutes.pdfToolsHub,
  'qrHistory': AppRoutes.qrHistory,
  'qrGenerator': AppRoutes.qrGenerator,
  'export': 'notAllowed',
  'exportSuccess': 'notAllowed',
  'backup': AppRoutes.backup,
  'localBackup': AppRoutes.settings,
  'importExport': AppRoutes.settings,
  'trash': AppRoutes.trash,
  'settings': AppRoutes.settings,
  'themes': AppRoutes.themes,
  'premium': AppRoutes.premium,
  'pdfSettings': AppRoutes.pdfSettings,
  'savedEmails': AppRoutes.settings,
  'appLanguage': AppRoutes.appLanguage,
  'appLockSettings': AppRoutes.settings,
  'pinSetup': AppRoutes.settings,
  'pinVerify': AppRoutes.settings,
  'lock': 'notAllowed',
  'help': AppRoutes.help,
  'feedback': AppRoutes.feedback,
  'about': AppRoutes.about,
  'privacy': AppRoutes.privacy,
  'terms': AppRoutes.terms,
  'storage': AppRoutes.storage,
  'account': AppRoutes.account,
  'deleteAccount': AppRoutes.account,
  'gallery': 'notAllowed',
  'components': 'notAllowed',
  'databaseDev': 'notAllowed',
  'libraryDev': 'notAllowed',
  'storageDev': 'notAllowed',
  'scanLab': 'notAllowed',
  'drawerSignedIn': 'notAllowed',
  'drawerSignedOut': 'notAllowed',
  'drawerToolsOther': 'notAllowed',
};

String _result(ExternalLink link) =>
    link is LinkToScreen ? link.route : link.kind;

void main() {
  test('every registered route has an external-link decision', () {
    expect(
      kExternalLinkPolicies.keys.toSet(),
      kAllAppRoutes.map((AppRouteSpec s) => s.path).toSet(),
    );
    expect(
      _expected.keys.toSet(),
      kAllAppRoutes.map((AppRouteSpec s) => s.name).toSet(),
    );
  });

  for (final AppRouteSpec spec in kAllAppRoutes) {
    test('${spec.name} opens ${_expected[spec.name]}', () {
      final String path = spec.path.replaceFirst(':id', 'abc');
      for (final String link in <String>[
        'docscanner://$path?id=abc',
        'docscanner:/$path/?id=abc',
      ]) {
        final ExternalLink parsed = parseExternalLink(link);
        expect(_result(parsed), _expected[spec.name]);
        if (spec.kind == AppRouteKind.devPreview) {
          expect(parsed, isNot(isA<LinkToScreen>()));
        }
      }
    });
  }

  test('no link opens a screen that is itself redirected or refused', () {
    for (final ExternalLinkPolicy policy in kExternalLinkPolicies.values) {
      final String? instead = policy.route;
      if (instead == null) continue;
      expect(
        kExternalLinkPolicies[instead]!.action,
        anyOf(ExternalLinkAction.open, ExternalLinkAction.document),
      );
    }
  });

  test('both link forms work and unused parameters are dropped', () {
    expect(_result(parseExternalLink('docscanner://settings')), '/settings');
    expect(_result(parseExternalLink('DOCSCANNER:///trash')), '/trash');
    expect(_result(parseExternalLink('docscanner://')), 'home');
    expect(_result(parseExternalLink('docscanner:///')), 'home');
    expect(
      _result(
        parseExternalLink(
          'docscanner:///premium?plan=yearly&state=x&dialog=buy#now',
        ),
      ),
      '/premium',
    );
  });

  test('documents and folders keep only a well-formed id and page', () {
    final LinkToDocument document =
        parseExternalLink('docscanner://viewer/saved?id=a-B_9&page=12&state=x')
            as LinkToDocument;
    expect(document.route, AppRoutes.savedViewer);
    expect(document.id, 'a-B_9');
    expect(document.page, 12);
    final LinkToDocument alias =
        parseExternalLink('docscanner:///page-manager?id=x&page=3')
            as LinkToDocument;
    expect(alias.route, AppRoutes.pageManager);
    expect(alias.page, 0);
    expect(
      (parseExternalLink('docscanner:///folders/f1') as LinkToFolder).id,
      'f1',
    );
  });

  test('hostile and malformed links are refused', () {
    final String id = 'a' * 65;
    for (final String link in <String>[
      '',
      'settings',
      '/settings',
      '/account/delete',
      'https://settings',
      'javascript:alert(1)',
      'file:///settings',
      'docscanner:settings',
      'docscanner:/settings',
      'docscanner:////settings',
      'docscanner:///nope',
      'docscanner:///settings/nope',
      'docscanner:///Settings',
      'docscanner:///settings/../account/delete',
      'docscanner:///settings/./pdf',
      'docscanner:///settings/%2e%2e/account',
      'docscanner:///settings%2Fpdf',
      'docscanner:///%73ettings',
      'docscanner:///%2573ettings',
      'docscanner:///%zz',
      r'docscanner:///settings\pdf',
      'docscanner:///settings\u0000',
      'docscanner:///settings\n/pdf',
      'docscanner:///set tings',
      'docscanner://user:pass@settings',
      'docscanner://settings:80',
      'docscanner://[::1]/settings',
      'docscanner:///folders',
      'docscanner:///folders/',
      'docscanner:///folders/:id',
      'docscanner:///folders/a/b',
      'docscanner:///folders/$id',
      'docscanner:///viewer/pages',
      'docscanner:///viewer/pages?id=',
      'docscanner:///viewer/pages?id=$id',
      'docscanner:///viewer/pages?id=a&id=b',
      'docscanner:///viewer/pages?id=a%2Fb',
      'docscanner:///viewer/pages?id=..%2F..',
      'docscanner:///viewer/pages?id=%2561',
      'docscanner:///viewer/pages?id=%00',
      'docscanner:///viewer/pages?id=%FF',
      'docscanner:///viewer/pages?id=%zz',
      "docscanner:///viewer/pages?id=a'--",
      'docscanner:///viewer/saved?id=a&page=-1',
      'docscanner:///viewer/saved?id=a&page=9999',
      'docscanner:///viewer/saved?id=a&page=1&page=2',
      'docscanner:///search?q=${'a' * 600}',
    ]) {
      expect(parseExternalLink(link), isA<LinkInvalid>(), reason: link);
    }
  });

  test('random text never throws', () {
    final Random random = Random(8);
    const String alphabet = r'docscanner:/?#&=%.[]@\folders viewer id é0';
    for (int i = 0; i < 20000; i++) {
      final String tail = String.fromCharCodes(<int>[
        for (int n = random.nextInt(30); n > 0; n--)
          alphabet.codeUnitAt(random.nextInt(alphabet.length)),
      ]);
      parseExternalLink(tail);
      parseExternalLink('docscanner://$tail');
      parseExternalLink('docscanner:///viewer/pages?$tail');
    }
  });
}
