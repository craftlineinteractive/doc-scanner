import '../domain/faq.dart';

/// IMPORTANT: Every FAQ answer below must be reviewed by the product owner
/// before release (tracked in `docs/RELEASE_BLOCKERS.md`).
const List<FaqItem> kFaqItems = <FaqItem>[
  // Scanning (3)
  FaqItem(
    id: 'faq_where_stored',
    category: FaqCategory.scanning,
    question: 'Where are my scanned documents stored?',
    answer:
        'Your documents, pages, and edits are stored on this device. Doc Scanner does not store your scanned files on its own servers.',
  ),
  FaqItem(
    id: 'faq_auto_crop_filters',
    category: FaqCategory.scanning,
    question: 'How do auto crop and enhancement filters work?',
    answer:
        'When you capture a page, Doc Scanner detects the document edges automatically and lets you adjust corners before applying filters such as Auto Enhance, Vivid Light, or Black & White on your device.',
  ),
  FaqItem(
    id: 'faq_scan_modes',
    category: FaqCategory.scanning,
    question: 'What scan modes are available in the camera?',
    answer:
        'You can switch between Document, ID Card (front and back layout), Book (two-page split), Photo, QR Scanner, and Signature capture right from the camera mode bar.',
  ),

  // Organising (3)
  FaqItem(
    id: 'faq_folders_tags_favs',
    category: FaqCategory.organising,
    question: 'How do folders, tags, and favourites work?',
    answer:
        'Folders group related scans in one place, colour-coded tags let you label a document across multiple topics, and Favourites pin your most-needed files for quick access from Home.',
  ),
  FaqItem(
    id: 'faq_trash_30_days',
    category: FaqCategory.organising,
    question: 'How long do deleted documents stay in Trash?',
    answer:
        'Items moved to Trash stay there for 30 days before being removed automatically. You can restore any item or permanently delete it early from the Trash screen.',
  ),
  FaqItem(
    id: 'faq_search_docs',
    category: FaqCategory.organising,
    question: 'Can I search inside my documents?',
    answer:
        'Yes. Global Search checks document titles, folder names, tags, and extracted text. Locked documents hide their text snippets until you unlock them.',
  ),

  // Export and PDF (2)
  FaqItem(
    id: 'faq_export_formats',
    category: FaqCategory.exportPdf,
    question: 'Which formats can I export my scans to?',
    answer:
        'You can export scans as PDF, JPG, PNG, Word, or plain TXT, and choose page size, orientation, margins, and quality before saving or sharing.',
  ),
  FaqItem(
    id: 'faq_pdf_tools',
    category: FaqCategory.exportPdf,
    question: 'What PDF tools are included?',
    answer:
        'The PDF Toolkit lets you merge PDFs, split pages, compress file size, change page size, rotate or delete pages, convert images or text to PDF, add passwords, unlock protected PDFs, and add signatures or watermarks.',
  ),

  // Text recognition (2)
  FaqItem(
    id: 'faq_ocr_offline',
    category: FaqCategory.ocr,
    question: 'Why does text recognition ask to download a language?',
    answer:
        'Text recognition runs offline on your device. English is built in, and downloading extra language packs lets you recognise text in other scripts without sending your pages to a server.',
  ),
  FaqItem(
    id: 'faq_ocr_edit_copy',
    category: FaqCategory.ocr,
    question: 'Can I edit or copy extracted text?',
    answer:
        'Yes. On the OCR Result screen you can switch to Edit mode to correct any words, preview the original scanned page alongside the text, or copy the text to your clipboard.',
  ),

  // Backup and privacy (3)
  FaqItem(
    id: 'faq_drive_backup',
    category: FaqCategory.backupPrivacy,
    question: 'How does Google Drive backup work?',
    answer:
        'When you enable Backup and Sync, Doc Scanner uploads your backups to a hidden app data folder inside your own Google Drive. Doc Scanner never receives or stores your documents on its own servers.',
  ),
  FaqItem(
    id: 'faq_account_purpose',
    category: FaqCategory.backupPrivacy,
    question: 'What is my Doc Scanner account used for?',
    answer:
        'Signing in with Google is used only to identify your account, connect your own Google Drive for optional backups, and keep track of your subscription status.',
  ),
  FaqItem(
    id: 'faq_restore_backup',
    category: FaqCategory.backupPrivacy,
    question: 'How do I restore a backup on a new phone?',
    answer:
        'Sign in with the same Google account in Backup and Sync, open Restore from Drive, pick the backup snapshot, and confirm to bring your documents back.',
  ),

  // Premium (3)
  FaqItem(
    id: 'faq_premium_includes',
    category: FaqCategory.premium,
    question: 'What does Doc Scanner Pro include?',
    answer:
        'Doc Scanner Pro unlocks unlimited text recognition, full PDF editing and conversion tools, Word export, PDF password protection, Pro accent themes, and automated Google Drive cloud backup without ads or watermarks.',
  ),
  FaqItem(
    id: 'faq_cancel_subscription',
    category: FaqCategory.premium,
    question: 'How do I cancel my subscription?',
    answer:
        'Subscriptions are billed and managed by Google Play, not inside Doc Scanner. Open Google Play, go to Payments & subscriptions, select Doc Scanner, and choose Cancel subscription.',
  ),
  FaqItem(
    id: 'faq_restore_purchase',
    category: FaqCategory.premium,
    question: 'How do I restore my Pro subscription?',
    answer:
        'Make sure your phone is signed in to the Google Play account used for the purchase, then open the Upgrade screen and tap Restore Purchase.',
  ),

  // Security (2)
  FaqItem(
    id: 'faq_app_lock_pin',
    category: FaqCategory.security,
    question: 'How does App Lock work if I forget my PIN?',
    answer:
        'Your PIN is stored only on this device and Doc Scanner cannot see or reset it for you. If you forget your PIN, you can confirm your signed-in Google account in Forgot PIN to turn App Lock off, or reinstall the app if signed out.',
  ),
  FaqItem(
    id: 'faq_contact_support',
    category: FaqCategory.security,
    question: 'How can I report a bug or contact support?',
    answer:
        'Open Contact us from Help & FAQ or the menu drawer to write a message. Your email app will open with your message ready to send—no documents or personal files are attached automatically.',
  ),
];
