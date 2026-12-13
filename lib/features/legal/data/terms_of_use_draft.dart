import '../../../core/constants/app_config.dart';
import '../domain/legal_document.dart';

/// DRAFT Terms of Use — must be reviewed by a qualified lawyer before release.
const LegalDocument kTermsOfUseDraft = LegalDocument(
  title: 'Terms of Use',
  lastUpdatedLabel: 'Last updated: ${AppConfig.legalEffectiveDate}',
  sections: <LegalSection>[
    LegalSection(
      heading: 'Draft notice',
      paragraphs: <String>[
        'This is an unreviewed draft prepared for UI preview. It must be reviewed and finalised by a qualified lawyer before public release.',
      ],
    ),
    LegalSection(
      heading: '1. Acceptance of terms',
      paragraphs: <String>[
        'By installing or using Doc Scanner, provided by [${AppConfig.developerName}], you agree to these Terms of Use.',
      ],
    ),
    LegalSection(
      heading: '2. Licence to use the app',
      paragraphs: <String>[
        'We grant you a personal, non-exclusive, non-transferable, revocable licence to use Doc Scanner on compatible Android devices for lawful personal or business document scanning.',
      ],
    ),
    LegalSection(
      heading: '3. Acceptable use',
      bullets: <String>[
        'Do not reverse engineer, tamper with, or attempt to bypass app security or billing controls.',
        'Do not use the app to process unlawful content or infringe the intellectual property or privacy rights of others.',
      ],
    ),
    LegalSection(
      heading: '4. Subscriptions & Google Play',
      paragraphs: <String>[
        'Doc Scanner Pro features may be offered through auto-renewing subscriptions or passes billed through Google Play. You can manage or cancel your subscription at any time in your Google Play account settings.',
      ],
    ),
    LegalSection(
      heading: '5. Your content & backups',
      paragraphs: <String>[
        'You retain full ownership of all documents you scan or import. Because files stay on your device or in your own Google Drive, you are responsible for keeping backups of important records.',
      ],
    ),
    LegalSection(
      heading: '6. No warranty & limitation of liability',
      paragraphs: <String>[
        'Doc Scanner is provided "as is" and "as available" without warranties of any kind. To the maximum extent permitted by law, [${AppConfig.developerName}] is not liable for indirect, incidental, or consequential damages, or for loss of locally stored files.',
      ],
    ),
    LegalSection(
      heading: '7. Termination',
      paragraphs: <String>[
        'You may stop using Doc Scanner or delete your account at any time. We may suspend access to online account features if these Terms are breached.',
      ],
    ),
    LegalSection(
      heading: '8. Governing law & contact',
      paragraphs: <String>[
        'These Terms are governed by the laws of [Jurisdiction]. For questions, contact [${AppConfig.supportEmail}].',
      ],
    ),
  ],
);
