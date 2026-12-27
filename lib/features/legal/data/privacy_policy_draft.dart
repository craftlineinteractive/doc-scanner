import '../../../core/constants/app_config.dart';
import '../domain/legal_document.dart';

/// DRAFT Privacy Policy — must be reviewed by a qualified lawyer before release.
const LegalDocument kPrivacyPolicyDraft = LegalDocument(
  title: 'Privacy Policy',
  lastUpdatedLabel: 'Last updated: ${AppConfig.legalEffectiveDate}',
  sections: <LegalSection>[
    LegalSection(
      heading: 'Draft notice',
      paragraphs: <String>[
        'This is an unreviewed draft prepared for UI preview. It must be reviewed and finalised by a qualified lawyer before public release.',
      ],
    ),
    LegalSection(
      heading: '1. Who we are',
      paragraphs: <String>[
        'Doc Scanner is developed by [${AppConfig.developerName}]. If you have questions about this policy, contact us at [${AppConfig.supportEmail}].',
      ],
    ),
    LegalSection(
      heading: '2. Your documents stay on your device',
      paragraphs: <String>[
        'Scanned pages, PDFs, extracted OCR text, signatures, folders, tags, and app settings remain stored locally on your device. We do not upload your documents to our own servers.',
      ],
    ),
    LegalSection(
      heading: '3. Optional Google Drive backups',
      paragraphs: <String>[
        'If you turn on Backup and Sync, encrypted or packaged backup files are written directly to the hidden app data folder in your own Google Drive. Doc Scanner servers never receive or read your backup files.',
      ],
    ),
    LegalSection(
      heading: '4. Google sign-in & subscription records',
      paragraphs: <String>[
        'If you sign in with Google, your name and email address are kept on your device to show which Google Drive is connected. We run no server and receive neither. Subscriptions are handled by Google Play; your device only checks with Google Play whether Pro is active.',
      ],
    ),
    LegalSection(
      heading: '5. Purchases & analytics',
      paragraphs: <String>[
        'Pro subscriptions and purchases are processed by Google Play Billing; we do not collect or store payment card details.',
        'Usage analytics are off by default and strictly opt-in if enabled in a future release.',
      ],
    ),
    LegalSection(
      heading: '6. Device permissions we request',
      bullets: <String>[
        'Camera: used only to capture document pages, ID cards, books, signatures, and QR codes.',
        'Photos and files: used only when you choose to import existing images/PDFs or save/export scans.',
      ],
    ),
    LegalSection(
      heading: '7. No sale of personal data',
      paragraphs: <String>[
        'We do not sell, rent, or trade your personal information or scan data with third parties.',
      ],
    ),
    LegalSection(
      heading: '8. Your choices',
      paragraphs: <String>[
        'Doc Scanner has no accounts of its own. Signing in with Google only connects your own Google Drive for backups. You can sign out or switch to another Google account at any time from Account; documents on your device stay where they are. You can delete backups from your Google Drive yourself.',
      ],
    ),
    LegalSection(
      heading: "9. Children's privacy",
      paragraphs: <String>[
        'Doc Scanner is not directed to children under 13 (or the minimum age required in your region), and we do not knowingly collect personal data from children.',
      ],
    ),
    LegalSection(
      heading: '10. Changes & contact',
      paragraphs: <String>[
        'We may update this Privacy Policy from time to time and will update the effective date above. Contact [${AppConfig.supportEmail}] with any privacy request.',
      ],
    ),
  ],
);
