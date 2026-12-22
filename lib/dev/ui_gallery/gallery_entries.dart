import '../../app/routes.dart';

/// Single source of truth model representing an entry in the UI Gallery.
class GalleryEntry {
  const GalleryEntry({
    required this.group,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.mockupFolder,
    required this.mockupFrame,
    this.badge,
  });

  final String group;
  final String title;
  final String subtitle;
  final String route;
  final String mockupFolder;
  final String mockupFrame;
  final String? badge;
}

/// Represents a numbered section of gallery entries.
class GallerySection {
  const GallerySection({
    required this.number,
    required this.title,
    required this.items,
  });

  final String number;
  final String title;
  final List<GalleryEntry> items;
}

/// Complete grouped gallery sections for UI Gallery screen.
const List<GallerySection> kGallerySections = <GallerySection>[
  GallerySection(
    number: '00',
    title: 'Design System & Primitives',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '00_design_system',
        title: 'Components Gallery',
        subtitle: 'Buttons, Inputs, Cards, Chips, Sheets, and Dialogs',
        route: AppRoutes.components,
        mockupFolder: 'mockups/DocScanner/00_design_system',
        mockupFrame: 'DESIGN.md primitives',
        badge: 'M1',
      ),
    ],
  ),
  GallerySection(
    number: '01',
    title: '01_home',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '01_home',
        title: '01 Home Screen (List)',
        subtitle: 'Main screen, OCR banner, folders & doc cards (top-bar search icon)',
        route: '${AppRoutes.home}?mode=list',
        mockupFolder:
            'Owner change v2: differs from mockups/DocScanner/01_home/01_home_screen (see docs/UI_CHANGES_V2.md)',
        mockupFrame: '01 (List)',
        badge: 'List',
      ),
      GalleryEntry(
        group: '01_home',
        title: '01 Home Screen (Grid)',
        subtitle: '2-column documents grid layout with preview tiles',
        route: '${AppRoutes.home}?mode=grid',
        mockupFolder:
            'Owner change v2: differs from mockups/DocScanner/01_home/01_home_screen (see docs/UI_CHANGES_V2.md)',
        mockupFrame: '02 (Grid)',
        badge: 'Grid',
      ),
      GalleryEntry(
        group: '01_home',
        title: '02 Home Overflow Menu',
        subtitle: 'Three-dot contextual popup over dimmed home',
        route: '${AppRoutes.home}?overflow=true',
        mockupFolder: 'mockups/DocScanner/01_home/02_home_overflow_menu',
        mockupFrame: '01 (Menu)',
        badge: 'Menu',
      ),
      GalleryEntry(
        group: '01_home',
        title: '02 Home Overflow (Import Expanded)',
        subtitle: 'Import submenu expanded with format chips',
        route: '${AppRoutes.home}?overflow=true&importExpanded=true',
        mockupFolder: 'mockups/DocScanner/01_home/02_home_overflow_menu',
        mockupFrame: '02 (Import Expanded)',
        badge: 'Expanded',
      ),
      GalleryEntry(
        group: '01_home',
        title: 'Home with no folders and no documents',
        subtitle: 'Normal Home sections with Folders create icon and compact inline hint',
        route: AppRoutes.homeEmpty,
        mockupFolder:
            'Owner change v2: differs from mockups/DocScanner/01_home/03_home_empty_state (see docs/UI_CHANGES_V2.md)',
        mockupFrame: '01 (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '01_home',
        title: '04 Add Document Sheet',
        subtitle: 'Import from gallery, PDF, or files modal',
        route: '${AppRoutes.home}?addSheet=true',
        mockupFolder: 'mockups/DocScanner/01_home/04_add_document_sheet',
        mockupFrame: '01 (Add Sheet)',
        badge: 'Sheet',
      ),
    ],
  ),
  GallerySection(
    number: '02',
    title: '02_navigation_drawer',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '02_navigation_drawer',
        title: '01 Drawer Default (General Expanded)',
        subtitle: 'Signed-in header, sync status, General accordion open',
        route: AppRoutes.drawerSignedIn,
        mockupFolder:
            'mockups/DocScanner/02_navigation_drawer/01_drawer_default_general_expanded',
        mockupFrame: '01 (Default)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '02_navigation_drawer',
        title: '02 Drawer Signed Out',
        subtitle: 'Sign in with Google CTA header',
        route: AppRoutes.drawerSignedOut,
        mockupFolder:
            'mockups/DocScanner/02_navigation_drawer/02_drawer_signed_out',
        mockupFrame: '01 (Signed Out)',
        badge: 'Auth',
      ),
      GalleryEntry(
        group: '02_navigation_drawer',
        title: '03 Drawer Tools & Other Expanded',
        subtitle: 'PDF tools, signature, QR tools accordion open',
        route: AppRoutes.drawerToolsOther,
        mockupFolder:
            'mockups/DocScanner/02_navigation_drawer/03_drawer_tools_and_other_expanded',
        mockupFrame: '01 (Tools Expanded)',
        badge: 'Accordion',
      ),
    ],
  ),
  GallerySection(
    number: '03',
    title: '03_camera',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: Document (default)',
        subtitle: 'Document mode viewfinder, auto-detection and shutter bar',
        route: '${AppRoutes.camera}?mode=document',
        mockupFolder:
            'mockups/DocScanner/03_camera/01_camera_screen_photo_mode_layout',
        mockupFrame: '01 (Document)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: Photo mode layout',
        subtitle: 'Photo capture frame with aspect ratio hints',
        route: '${AppRoutes.camera}?mode=photo',
        mockupFolder:
            'mockups/DocScanner/03_camera/01_camera_screen_photo_mode_layout',
        mockupFrame: '02 (Photo)',
        badge: 'Mode',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: Settings panel open',
        subtitle:
            '10-tile camera settings grid with sound, level, grid toggles',
        route: '${AppRoutes.camera}?panel=settings',
        mockupFolder:
            'mockups/DocScanner/03_camera/02_camera_settings_panel_suite_4_frames',
        mockupFrame: '01 (Settings Panel)',
        badge: 'Panel',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: Scan Quality sheet open',
        subtitle: 'Dark modal picker for Standard, High, and Max quality',
        route: '${AppRoutes.camera}?panel=quality',
        mockupFolder:
            'mockups/DocScanner/03_camera/02_camera_settings_panel_suite_4_frames',
        mockupFrame: '02 (Quality Sheet)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: Flash states (Auto)',
        subtitle: 'Top bar flash indicator toggled to Auto state',
        route: '${AppRoutes.camera}?mode=document&flash=auto',
        mockupFolder:
            'mockups/DocScanner/03_camera/02_camera_settings_panel_suite_4_frames',
        mockupFrame: '03 (Flash Auto)',
        badge: 'State',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: ID Card dialog',
        subtitle: 'Single Side vs Both Sides scan option cards',
        route: '${AppRoutes.camera}?mode=idCard&dialog=idCard',
        mockupFolder: 'mockups/DocScanner/03_camera/03_mode_id_card_dialog',
        mockupFrame: '01 (ID Card Dialog)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: Book dialog',
        subtitle: 'Single Page, Two Pages, Flatten Curved options',
        route: '${AppRoutes.camera}?mode=book&dialog=book',
        mockupFolder: 'mockups/DocScanner/03_camera/04_mode_book_dialog',
        mockupFrame: '01 (Book Dialog)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: Photo size dialog',
        subtitle: '2-column draggable reorderable photo preset sizes',
        route: '${AppRoutes.camera}?mode=photo&dialog=photo',
        mockupFolder:
            'mockups/DocScanner/03_camera/05_mode_photo_id_photo_editor',
        mockupFrame: '01 (Photo Sizes)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: Signature mode',
        subtitle: 'High contrast viewfinder for signature capture',
        route: '${AppRoutes.camera}?mode=signature',
        mockupFolder: 'mockups/DocScanner/03_camera/06_mode_signature',
        mockupFrame: '01 (Signature)',
        badge: 'Mode',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: QR Scanner mode',
        subtitle: 'Square viewfinder with animated scan line',
        route: '${AppRoutes.camera}?mode=qrScanner',
        mockupFolder: 'mockups/DocScanner/03_camera/07_mode_qr_scanner',
        mockupFrame: '01 (QR Scanner)',
        badge: 'Mode',
      ),
      GalleryEntry(
        group: '03_camera',
        title: 'Camera: OCR dialog',
        subtitle: 'Edge AI on-device model and language selection dialog',
        route: '${AppRoutes.camera}?mode=ocrText&dialog=ocr',
        mockupFolder: 'mockups/DocScanner/03_camera/08_mode_ocr_text_dialog',
        mockupFrame: '01 (OCR Dialog)',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '04',
    title: '04_scan_review',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '04_scan_review',
        title: '01 Adjust Crop Default',
        subtitle: 'Dark adjust screen, quadrilateral 4-point crop handles',
        route: AppRoutes.adjust,
        mockupFolder:
            'mockups/DocScanner/04_scan_review/01_adjust_crop_default',
        mockupFrame: '01 (Adjust Default)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '02 Adjust Dragging Corner',
        subtitle: 'Active corner drag with 2.5x circular magnifier loupe',
        route: '${AppRoutes.adjust}?drag=true',
        mockupFolder:
            'mockups/DocScanner/04_scan_review/02_adjust_dragging_corner',
        mockupFrame: '01 (Dragging Loupe)',
        badge: 'Loupe',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '03 Filter Bottom Sheet',
        subtitle: '5 presets (Auto Enhance, Vivid Light, Grayscale, etc.)',
        route: '${AppRoutes.adjust}?sheet=filters',
        mockupFolder:
            'mockups/DocScanner/04_scan_review/03_filter_bottom_sheet',
        mockupFrame: '01 (Filters Sheet)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '04A Document Name Dialog',
        subtitle: 'Prefilled name input with autofocus and selection',
        route: '${AppRoutes.adjust}?dialog=doc_name',
        mockupFolder:
            'mockups/DocScanner/04_scan_review/04_doc_name_dialog_and_crop_shape_sheet',
        mockupFrame: '01 (Doc Name)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '04B Crop Shape Sheet',
        subtitle: 'Free, Original, A4, Letter, Square aspect ratio radios',
        route: '${AppRoutes.adjust}?sheet=shape',
        mockupFolder:
            'mockups/DocScanner/04_scan_review/04_doc_name_dialog_and_crop_shape_sheet',
        mockupFrame: '02 (Crop Shape)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '05 Review - Default',
        subtitle: 'Light theme multi-page review, bottom toolbar, 2 / 5 pill',
        route: AppRoutes.reviewScan,
        mockupFolder:
            'mockups/DocScanner/04_scan_review/05_review_scan_suite_5_frames',
        mockupFrame: '01 (Review Default)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '05 Review - Crop Open',
        subtitle: 'Crop sub-toolbar with Free, Auto Detect sparkle, Flip',
        route: '${AppRoutes.reviewScan}?mode=crop',
        mockupFolder:
            'mockups/DocScanner/04_scan_review/05_review_scan_suite_5_frames',
        mockupFrame: '02 (Crop Toolbar)',
        badge: 'Sub-mode',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '05 Review - Color Open',
        subtitle: 'Horizontal filter strip with Apply to all pages toggle',
        route: '${AppRoutes.reviewScan}?mode=color',
        mockupFolder:
            'mockups/DocScanner/04_scan_review/05_review_scan_suite_5_frames',
        mockupFrame: '03 (Color Strip)',
        badge: 'Sub-mode',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '05 Review - Arrange Pages',
        subtitle: '2-column page grid with drag-and-drop reordering',
        route: AppRoutes.arrangePages,
        mockupFolder:
            'mockups/DocScanner/04_scan_review/05_review_scan_suite_5_frames',
        mockupFrame: '04 (Arrange Pages)',
        badge: 'Reorder',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '05 Review - Delete Page Dialog',
        subtitle: 'Confirmation dialog: Page N will be removed',
        route: '${AppRoutes.reviewScan}?dialog=delete',
        mockupFolder:
            'mockups/DocScanner/04_scan_review/05_review_scan_suite_5_frames',
        mockupFrame: '05 (Delete Page Dialog)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '04_scan_review',
        title: '05 Review - Discard Scan Dialog',
        subtitle: 'Warning dialog: All N pages will be lost',
        route: '${AppRoutes.reviewScan}?dialog=discard',
        mockupFolder:
            'mockups/DocScanner/04_scan_review/05_review_scan_suite_5_frames',
        mockupFrame: '05 (Discard Dialog)',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '05',
    title: '05_document_viewer',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '05_document_viewer',
        title: '01 Post-Scan Viewer - 01 Default',
        subtitle: '9-tool bottom bar, 1/3 pill, pinch-zoom A4 canvas',
        route: '${AppRoutes.postScanViewer}?tier=main',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/01_post_scan_viewer_suite_5_frames',
        mockupFrame: '01 (Default)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '01 Post-Scan Viewer - 02 Edit Tier',
        subtitle: 'Editing Mode banner & 2nd-tier floating sub-tool row',
        route: '${AppRoutes.postScanViewer}?tier=edit',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/01_post_scan_viewer_suite_5_frames',
        mockupFrame: '02 (Edit Tier)',
        badge: 'Edit',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '01 Post-Scan Viewer - 03 Crop Tier',
        subtitle: '3rd-tier elevated crop bar, CropOverlay & aspect ratios',
        route: '${AppRoutes.postScanViewer}?tier=crop',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/01_post_scan_viewer_suite_5_frames',
        mockupFrame: '03 (Crop Tier)',
        badge: 'Crop',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '01 Post-Scan Viewer - 04 OCR Panel',
        subtitle: 'OCR accuracy chip, highlighted text & extracted preview',
        route: '${AppRoutes.postScanViewer}?panel=ocr',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/01_post_scan_viewer_suite_5_frames',
        mockupFrame: '04 (OCR Panel)',
        badge: 'OCR',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '01 Post-Scan Viewer - 05 More Options',
        subtitle: '7 action rows: rename, move, favorites, reorder, delete',
        route: '${AppRoutes.postScanViewer}?panel=more',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/01_post_scan_viewer_suite_5_frames',
        mockupFrame: '05 (More Options)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '02 Saved Viewer - 1 Default',
        subtitle: 'Light theme canvas (#F4F6FA), 6-tool bar, 1/5 page pill',
        route: '${AppRoutes.savedViewer}?frame=1',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/02_saved_document_viewer_suite_5_frames',
        mockupFrame: '01 (Default)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '02 Saved Viewer - 2 Edit Choice Dialog',
        subtitle: 'Modal: Original document vs Last edited document',
        route: '${AppRoutes.savedViewer}?frame=2',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/02_saved_document_viewer_suite_5_frames',
        mockupFrame: '02 (Edit Choice)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '02 Saved Viewer - 3 Edit Sub-Row',
        subtitle: 'Sub-tool row: Crop, Color, Rotate, Erase, Sign, Watermark',
        route: '${AppRoutes.savedViewer}?frame=3',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/02_saved_document_viewer_suite_5_frames',
        mockupFrame: '03 (Edit Sub-Row)',
        badge: 'Sub-Row',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '02 Saved Viewer - 4 Crop Nested Sub-Row',
        subtitle: '3-tier toolbar stack with interactive quad crop handles',
        route: '${AppRoutes.savedViewer}?frame=4',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/02_saved_document_viewer_suite_5_frames',
        mockupFrame: '04 (Crop Sub-Row)',
        badge: 'Crop',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '02 Saved Viewer - 5 PDF Sub-Row & More',
        subtitle: 'PDF sub-row & More PDF Options bottom sheet',
        route: '${AppRoutes.savedViewer}?frame=5',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/02_saved_document_viewer_suite_5_frames',
        mockupFrame: '05 (PDF Sub-Row & Sheet)',
        badge: 'PDF',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '03 Page Manager - 1 Default Grid',
        subtitle: '2-column page grid, Cloud Synced status & Dual Pill FAB',
        route: '${AppRoutes.pageManager}?state=grid',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/03_multi_page_manager_suite_3_frames',
        mockupFrame: '01 (Page Grid)',
        badge: 'Grid',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '03 Page Manager - 2 Action Drawer',
        subtitle: '3x2 action matrix, Move, Copy, Collage PRO & DPI info',
        route: '${AppRoutes.pageManager}?state=drawer',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/03_multi_page_manager_suite_3_frames',
        mockupFrame: '02 (Action Drawer)',
        badge: 'Drawer',
      ),
      GalleryEntry(
        group: '05_document_viewer',
        title: '03 Page Manager - 3 Search & Instant PDF',
        subtitle: 'In-doc search "Invoice", 2 occurrences & instant jump',
        route: '${AppRoutes.pageManager}?state=search&q=Invoice',
        mockupFolder:
            'mockups/DocScanner/05_document_viewer/03_multi_page_manager_suite_3_frames',
        mockupFrame: '03 (Search View)',
        badge: 'Search',
      ),
    ],
  ),
  GallerySection(
    number: '06',
    title: '06_pdf_tools',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '06_pdf_tools',
        title: '01 PDF Viewer Default',
        subtitle: 'Resting viewer, 6 pages, 68px bottom dock & page pill',
        route: '${AppRoutes.pdfViewer}?state=default',
        mockupFolder:
            'mockups/DocScanner/06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames',
        mockupFrame: '01 (Resting Viewer)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '06_pdf_tools',
        title: '02 PDF Toolkit Drawer Open',
        subtitle: '14 tools categorized, 9 document actions, conversions',
        route: '${AppRoutes.pdfViewer}?state=toolkit',
        mockupFolder:
            'mockups/DocScanner/06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames',
        mockupFrame: '02 (Toolkit Drawer)',
        badge: 'Toolkit',
      ),
      GalleryEntry(
        group: '06_pdf_tools',
        title: '03 In-Document Search',
        subtitle: 'Lexical search "Financial", 1/3 match counter & jump card',
        route: '${AppRoutes.pdfViewer}?state=search&q=Financial',
        mockupFolder:
            'mockups/DocScanner/06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames',
        mockupFrame: '03 (Search Mode)',
        badge: 'Search',
      ),
      GalleryEntry(
        group: '06_pdf_tools',
        title: '04 Contextual Help Modal',
        subtitle: 'How to Use PDF Tools, 5 numbered tips & Got It CTA',
        route: '${AppRoutes.pdfViewer}?state=help',
        mockupFolder:
            'mockups/DocScanner/06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames',
        mockupFrame: '04 (Help Modal)',
        badge: 'Help',
      ),
      GalleryEntry(
        group: '06_pdf_tools',
        title: '05 Add Password Dialog',
        subtitle: 'AES-256 encryption password dialog with visibility toggle',
        route: '${AppRoutes.pdfViewer}?state=password',
        mockupFolder:
            'mockups/DocScanner/06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames',
        mockupFrame: '02 (Add Password Dialog)',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '07',
    title: '07_ocr',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '07_ocr',
        title: '01 OCR Result Default',
        subtitle: '99.4% accuracy badge, consulting agreement, Copy/Share bar',
        route: '${AppRoutes.ocrResult}?state=default',
        mockupFolder: 'mockups/DocScanner/07_ocr/01_ocr_result_screen',
        mockupFrame: '01 (Default OCR)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '07_ocr',
        title: '02 OCR Editing Text',
        subtitle: 'Inline multiline text editor with Done action',
        route: '${AppRoutes.ocrResult}?state=editing',
        mockupFolder: 'mockups/DocScanner/07_ocr/01_ocr_result_screen',
        mockupFrame: '02 (Editing Text)',
        badge: 'Edit',
      ),
      GalleryEntry(
        group: '07_ocr',
        title: '03 OCR Original Preview Expanded',
        subtitle: 'Thumbnail expand toggle showing original document',
        route: '${AppRoutes.ocrResult}?state=preview',
        mockupFolder: 'mockups/DocScanner/07_ocr/01_ocr_result_screen',
        mockupFrame: '03 (Preview Expanded)',
        badge: 'Preview',
      ),
    ],
  ),
  GallerySection(
    number: '08',
    title: '08_trash',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '08_trash',
        title: '01 Trash - List Default',
        subtitle: 'Info banner, Folders (1), Documents (6), Days-left chips',
        route: '${AppRoutes.trash}?state=list',
        mockupFolder: 'mockups/DocScanner/08_trash/01_trash_suite_5_frames',
        mockupFrame: '01 (Trash List)',
        badge: 'List',
      ),
      GalleryEntry(
        group: '08_trash',
        title: '02 Trash - Empty State',
        subtitle: 'Trash is empty illustration, disabled 3-dot action',
        route: '${AppRoutes.trash}?state=empty',
        mockupFolder: 'mockups/DocScanner/08_trash/01_trash_suite_5_frames',
        mockupFrame: '02 (Empty State)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '08_trash',
        title: '03 Top Bar Menu Open',
        subtitle: 'Anchored popup with Select, Restore all, Empty trash',
        route: '${AppRoutes.trash}?state=menu',
        mockupFolder: 'mockups/DocScanner/08_trash/01_trash_suite_5_frames',
        mockupFrame: '03 (Menu Open)',
        badge: 'Menu',
      ),
      GalleryEntry(
        group: '08_trash',
        title: '04 Selection Mode (2 Selected)',
        subtitle: 'Round checkboxes, selection counter and bottom action bar',
        route: '${AppRoutes.trash}?state=selecting',
        mockupFolder: 'mockups/DocScanner/08_trash/01_trash_suite_5_frames',
        mockupFrame: '04 (Selection Mode)',
        badge: 'Select',
      ),
      GalleryEntry(
        group: '08_trash',
        title: '05A Item Options Sheet',
        subtitle: 'Item Options sheet with Restore and Delete forever',
        route: '${AppRoutes.trash}?state=options',
        mockupFolder: 'mockups/DocScanner/08_trash/01_trash_suite_5_frames',
        mockupFrame: '05 (Options Sheet)',
        badge: 'Options',
      ),
      GalleryEntry(
        group: '08_trash',
        title: '05B Delete Forever Dialog',
        subtitle: 'Destructive confirmation modal for permanent deletion',
        route: '${AppRoutes.trash}?state=deleteDialog',
        mockupFolder: 'mockups/DocScanner/08_trash/01_trash_suite_5_frames',
        mockupFrame: '05 (Delete Dialog)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '08_trash',
        title: '05C Restored Toast with Undo',
        subtitle: 'Restored to Home toast notification with Undo action',
        route: '${AppRoutes.trash}?state=toast',
        mockupFolder: 'mockups/DocScanner/08_trash/01_trash_suite_5_frames',
        mockupFrame: '05 (Toast with Undo)',
        badge: 'Toast',
      ),
    ],
  ),
  GallerySection(
    number: '09',
    title: '09_settings',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '09_settings',
        title: '01 Settings: Top (Backup & Appearance)',
        subtitle:
            'Backup & Sync, Appearance & Home with theme, format, shortcuts',
        route: '${AppRoutes.settings}?scroll=top',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '01 (Settings Top)',
        badge: 'Top',
      ),
      GalleryEntry(
        group: '09_settings',
        title: '02 Settings: Middle (PDF & Document)',
        subtitle: 'PDF settings, name format, scan quality, color filter',
        route: '${AppRoutes.settings}?scroll=middle',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '02 (Settings Middle)',
        badge: 'Middle',
      ),
      GalleryEntry(
        group: '09_settings',
        title: '03 Settings: Bottom (Camera & App)',
        subtitle: 'Camera toggles, sound, app options, reset button, version',
        route: '${AppRoutes.settings}?scroll=bottom',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '03 (Settings Bottom)',
        badge: 'Bottom',
      ),
      GalleryEntry(
        group: '09_settings',
        title: '04 Theme Dialog',
        subtitle: 'RadioDialog with System default, Light, and Dark',
        route: '${AppRoutes.settings}?dialog=theme',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '04 (Theme Dialog)',
        badge: 'Modal',
      ),
      GalleryEntry(
        group: '09_settings',
        title: '05 Scan Quality Dialog',
        subtitle: 'RadioDialog with Standard, High, and Original presets',
        route: '${AppRoutes.settings}?dialog=quality',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '05 (Quality Dialog)',
        badge: 'Modal',
      ),
      GalleryEntry(
        group: '09_settings',
        title: '06 Recent Documents Count Picker',
        subtitle: 'Count picker with 10, 25, 50, and 100 options',
        route: '${AppRoutes.settings}?dialog=count',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '06 (Count Picker)',
        badge: 'Picker',
      ),
      GalleryEntry(
        group: '09_settings',
        title: '07 Date and Time Format Picker',
        subtitle: 'Date format picker with 4 standard presentation patterns',
        route: '${AppRoutes.settings}?dialog=format',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '06 (Format Picker)',
        badge: 'Picker',
      ),
      GalleryEntry(
        group: '09_settings',
        title: '08 Reset Settings Confirmation',
        subtitle: 'Destructive modal confirm dialog with red button',
        route: '${AppRoutes.settings}?dialog=reset',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '06 (Reset Dialog)',
        badge: 'Destructive',
      ),
      GalleryEntry(
        group: '09_settings',
        title: '09 Hint Toast Notification',
        subtitle: 'Capsule toast: "Turn on Tags to use Favourite Documents"',
        route: '${AppRoutes.settings}?hint=true',
        mockupFolder:
            'mockups/DocScanner/09_settings/01_settings_suite_6_frames',
        mockupFrame: '06 (Hint Toast)',
        badge: 'Toast',
      ),
    ],
  ),
  GallerySection(
    number: '10',
    title: '10_premium',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '10_premium',
        title: '01 Premium Paywall (Yearly - Default)',
        subtitle:
            'Hero crown, 8-feature grid, yearly access (\$2.50/mo, \$29.99/yr), trial CTA',
        route: AppRoutes.premium,
        mockupFolder:
            'Owner change v2: differs from mockups/DocScanner/10_premium/01_premium_paywall (see docs/UI_CHANGES_V2.md)',
        mockupFrame: '01 (Yearly Plan)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '10_premium',
        title: '02 Premium Paywall (Monthly Selected)',
        subtitle: 'Monthly plan active (\$6.99/mo), Subscribe Monthly CTA',
        route: '${AppRoutes.premium}?plan=monthly',
        mockupFolder:
            'Owner change v2: differs from mockups/DocScanner/10_premium/01_premium_paywall (see docs/UI_CHANGES_V2.md)',
        mockupFrame: '01 (Monthly Plan)',
        badge: 'Monthly',
      ),
      GalleryEntry(
        group: '10_premium',
        title: '03 Premium Paywall (Weekly Selected)',
        subtitle: 'Weekly plan active (\$2.99/wk), Subscribe Weekly CTA',
        route: '${AppRoutes.premium}?plan=weekly',
        mockupFolder:
            'Owner change v2: differs from mockups/DocScanner/10_premium/01_premium_paywall (see docs/UI_CHANGES_V2.md)',
        mockupFrame: '01 (Weekly Plan)',
        badge: 'Weekly',
      ),
    ],
  ),
  GallerySection(
    number: '11',
    title: '11_first_run',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '11_first_run',
        title: 'Splash',
        subtitle: 'Indigo gradient launch screen with AppLogo (static preview)',
        route: '${AppRoutes.splash}?auto=false',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Splash (auto=false)',
        badge: 'M11',
      ),
      GalleryEntry(
        group: '11_first_run',
        title: 'Onboarding 1',
        subtitle:
            'Scan Anything Instantly with smartphone edge-detection illustration',
        route: '${AppRoutes.onboarding}?page=1',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Onboarding Page 1',
        badge: '1/3',
      ),
      GalleryEntry(
        group: '11_first_run',
        title: 'Onboarding 2',
        subtitle:
            'Enhance and Organize with split filter card and pastel folders',
        route: '${AppRoutes.onboarding}?page=2',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Onboarding Page 2',
        badge: '2/3',
      ),
      GalleryEntry(
        group: '11_first_run',
        title: 'Onboarding 3',
        subtitle:
            'Backup to Your Own Google Drive with encrypted cloud illustration',
        route: '${AppRoutes.onboarding}?page=3',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Onboarding Page 3',
        badge: '3/3',
      ),
      GalleryEntry(
        group: '11_first_run',
        title: 'Permissions: default',
        subtitle:
            'Camera (Required) and Photos and Files (Optional) permission cards',
        route: '${AppRoutes.permissions}?state=default',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Permissions Default',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '11_first_run',
        title: 'Permissions: denied',
        subtitle:
            'Denied camera status chip, warning banner, and Open Settings CTA',
        route: '${AppRoutes.permissions}?state=denied',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Permissions Denied',
        badge: 'Denied',
      ),
      GalleryEntry(
        group: '11_first_run',
        title: 'Sign-in: idle',
        subtitle:
            'Google Drive backup sign-in with trust row and Continue with Google',
        route: '${AppRoutes.signIn}?state=idle',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Sign-In Idle',
        badge: 'Idle',
      ),
      GalleryEntry(
        group: '11_first_run',
        title: 'Sign-in: loading',
        subtitle: 'Signing in spinner state with Skip button disabled',
        route: '${AppRoutes.signIn}?state=loading',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Sign-In Loading',
        badge: 'Loading',
      ),
      GalleryEntry(
        group: '11_first_run',
        title: 'Sign-in: error',
        subtitle: 'Connection error banner and Try again Google CTA',
        route: '${AppRoutes.signIn}?state=error',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Sign-In Error',
        badge: 'Error',
      ),
    ],
  ),
  GallerySection(
    number: '12',
    title: '12_search',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '12_search',
        title: 'Search: focused and empty',
        subtitle: 'Recent searches, quick filters, OCR switch, recently opened',
        route: '${AppRoutes.search}?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Search Empty Hub',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '12_search',
        title: 'Search: results for "invoice"',
        subtitle:
            '5 results (3 documents + 2 OCR snippets) with highlighted matches',
        route: '${AppRoutes.search}?state=results&q=invoice',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Search Results',
        badge: 'Results',
      ),
      GalleryEntry(
        group: '12_search',
        title: 'Search: no results',
        subtitle:
            'Empty state for unmatched query "xyzabc" with Clear search button',
        route: '${AppRoutes.search}?state=noResults&q=xyzabc',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Search No Results',
        badge: 'No Hits',
      ),
      GalleryEntry(
        group: '12_search',
        title: 'Search: filters sheet',
        subtitle:
            'Scrollable bottom sheet with Type, Folder, Date, and Sort options',
        route: '${AppRoutes.search}?state=filters&q=invoice',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M11_first_run_and_search.md)',
        mockupFrame: 'Search Filters Sheet',
        badge: 'Sheet',
      ),
    ],
  ),
  GallerySection(
    number: '13',
    title: '13_folders',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '13_folders',
        title: 'New folder sheet (empty)',
        subtitle:
            'Create folder sheet with 8 colors, 8 icons, and live preview',
        route: '${AppRoutes.home}?state=newFolder',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'New Folder Empty',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '13_folders',
        title: 'New folder sheet (duplicate name error, create disabled)',
        subtitle:
            'Duplicate validation error displayed in destructive helper text',
        route: '${AppRoutes.home}?state=newFolderError',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'New Folder Duplicate',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '13_folders',
        title: 'Folder detail: list (4 items)',
        subtitle:
            'Sample folder with color dot, item subtitle, and 4 docs',
        route: '/folders/folder_client_files',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Folder Detail List',
        badge: 'List',
      ),
      GalleryEntry(
        group: '13_folders',
        title: 'Folder detail: grid',
        subtitle: '2-column grid presentation inside folder',
        route: '/folders/folder_client_files?view=grid',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Folder Detail Grid',
        badge: 'Grid',
      ),
      GalleryEntry(
        group: '13_folders',
        title: 'Folder detail: empty',
        subtitle: 'Empty folder illustration with Scan and Import actions',
        route: '/folders/folder_client_files?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Folder Empty',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '13_folders',
        title: 'Folder options sheet',
        subtitle:
            'Rename, Change color and icon, Select items, and Delete folder',
        route: '/folders/folder_client_files?state=options',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Folder Options Sheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '13_folders',
        title: 'Rename folder dialog',
        subtitle: 'Prefilled folder rename modal with live validation',
        route: '/folders/folder_client_files?state=rename',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Rename Folder Dialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '13_folders',
        title: 'Delete folder confirmation',
        subtitle: 'Destructive confirm dialog showing contained document count',
        route: '/folders/folder_client_files?state=delete',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Delete Folder Dialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '13_folders',
        title: 'Move to folder sheet',
        subtitle:
            'Searchable destination picker with New folder, Uncategorized, Current',
        route: '${AppRoutes.home}?state=move',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Move To Folder Sheet',
        badge: 'Sheet',
      ),
    ],
  ),
  GallerySection(
    number: '14',
    title: '14_home_selection',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '14_home_selection',
        title: 'Home: sort sheet',
        subtitle: '6 sort criteria with Cancel and Apply actions',
        route: '${AppRoutes.home}?state=sort',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Sort Sheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '14_home_selection',
        title: 'Home: selection mode (3 selected)',
        subtitle:
            'SelectionTopBar, circular checkboxes, and 5-action bottom bar',
        route: '${AppRoutes.home}?state=selecting',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Home Selection Mode',
        badge: 'Select',
      ),
      GalleryEntry(
        group: '14_home_selection',
        title: 'Home: merge dialog',
        subtitle:
            'ReorderableListView, merged name, total pages, keep originals toggle',
        route: '${AppRoutes.home}?state=merge',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Merge Dialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '14_home_selection',
        title: 'Home: bulk delete confirmation',
        subtitle: 'Destructive dialog confirming move to Trash for 3 documents',
        route: '${AppRoutes.home}?state=bulkDelete',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Bulk Delete Dialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '14_home_selection',
        title: 'Home: "3 documents moved to Trash" toast with Undo',
        subtitle: 'Floating undo snackbar after bulk Trash operation',
        route: '${AppRoutes.home}?state=toast',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Bulk Delete Toast',
        badge: 'Toast',
      ),
      GalleryEntry(
        group: '14_home_selection',
        title: 'Home: document options sheet',
        subtitle:
            'Document summary header with Open, Rename, Move, Fav, Duplicate, Delete',
        route: '${AppRoutes.home}?state=docOptions',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Document Options Sheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '14_home_selection',
        title: 'Home: rename document dialog',
        subtitle: 'Validated DocNameDialog enforcing NameValidator rules',
        route: '${AppRoutes.home}?state=renameDoc',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M12_folders_and_home_selection.md)',
        mockupFrame: 'Rename Document Dialog',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '15',
    title: '15_export',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '15_export',
        title: 'Export: PDF default',
        subtitle: 'A4, High quality (3.4 MB), Auto orientation, Small margin',
        route: '${AppRoutes.export}?format=pdf',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'Export Sheet (PDF)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: JPG',
        subtitle: 'Resolution chips, quality slider 85, long-image switch',
        route: '${AppRoutes.export}?format=jpg',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'Export Sheet (JPG)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: PNG',
        subtitle: 'Lossless indicator with resolution and long-image options',
        route: '${AppRoutes.export}?format=png',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'Export Sheet (PNG)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: TXT',
        subtitle: 'OCR extraction info banner and page separator switch',
        route: '${AppRoutes.export}?format=txt',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'Export Sheet (TXT)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: Word (Pro gated)',
        subtitle: 'Gold crown badge and OCR layout advisory banner',
        route: '${AppRoutes.export}?format=word',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'Export Sheet (Word)',
        badge: 'Pro',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: Password dialog (empty)',
        subtitle: 'Protect PDF fields with visibility toggles and strength bar',
        route: '${AppRoutes.export}?state=passwordEmpty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'SetPasswordDialog (Empty)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: Password dialog (mismatch error)',
        subtitle: 'Confirm field showing Passwords don\'t match helper',
        route: '${AppRoutes.export}?state=passwordMismatch',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'SetPasswordDialog (Mismatch)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: Progress dialog (58%)',
        subtitle: 'Non-dismissable progress bar for Page 7 of 12',
        route: '${AppRoutes.export}?state=progress',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'ExportProgressDialog',
        badge: 'Progress',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: Failed dialog',
        subtitle: 'Failure alert with Close and Try again actions',
        route: '${AppRoutes.export}?state=failed',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'ExportFailedDialog',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '15_export',
        title: 'Export: Success screen',
        subtitle:
            'Check badge, path copy pill, Open/Share, and Drive upload card',
        route: AppRoutes.exportSuccess,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'ExportSuccessScreen',
        badge: 'Success',
      ),
    ],
  ),
  GallerySection(
    number: '16',
    title: '16_backup_sync',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Signed-out gate',
        subtitle: 'Cloud illustration, headline, Continue with Google button',
        route: '${AppRoutes.backup}?state=signedOut',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'BackupSignedOutGate',
        badge: 'Gate',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Never backed up (ready)',
        subtitle:
            'Account card, 42 documents • 420 MB, Back up now primary CTA',
        route: '${AppRoutes.backup}?state=ready',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'BackupSyncScreen (Ready)',
        badge: 'Ready',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Running (78%, 23 of 30 files)',
        subtitle: 'Progress ring, Wi-Fi upload indicator, Pause and Cancel',
        route: '${AppRoutes.backup}?state=running',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'BackupSyncScreen (Running)',
        badge: 'Running',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Paused',
        subtitle: 'Amber pause ring with Resume and Cancel buttons',
        route: '${AppRoutes.backup}?state=paused',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'BackupSyncScreen (Paused)',
        badge: 'Paused',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Complete',
        subtitle: 'Green check card with Restore from Drive and Back up again',
        route: '${AppRoutes.backup}?state=complete',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'BackupSyncScreen (Complete)',
        badge: 'Complete',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Error - Waiting for Wi-Fi',
        subtitle: 'Amber warning banner with Use mobile data action',
        route: '${AppRoutes.backup}?state=waitingForWifi',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'BackupError (Wi-Fi)',
        badge: 'Warning',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Error - Drive storage full',
        subtitle: 'Destructive banner with Manage storage action',
        route: '${AppRoutes.backup}?state=driveFull',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'BackupError (Drive Full)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Error - Sign-in expired',
        subtitle: 'Destructive banner with Sign in again action',
        route: '${AppRoutes.backup}?state=signInExpired',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'BackupError (Auth)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Restore sheet',
        subtitle: 'Pixel 8 snapshots radio list, advisory text, Restore CTA',
        route: '${AppRoutes.backup}?state=restoreSheet',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'RestoreSheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Restore progress dialog',
        subtitle: 'Non-dismissable Restoring 12 of 42 documents modal',
        route: '${AppRoutes.backup}?state=restoreProgress',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'RestoreProgressDialog',
        badge: 'Progress',
      ),
      GalleryEntry(
        group: '16_backup_sync',
        title: 'Backup: Auto backup frequency sheet',
        subtitle: 'Daily, Weekly, Monthly, Manual only RadioTile options',
        route: '${AppRoutes.backup}?state=frequencySheet',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M13_export_and_backup.md)',
        mockupFrame: 'AutoBackupFrequencySheet',
        badge: 'Sheet',
      ),
    ],
  ),
  GallerySection(
    number: '17',
    title: '17_ocr_languages',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '17_ocr_languages',
        title: 'OCR Language Picker Sheet',
        subtitle: 'Search bar, Downloaded & Available language rows',
        route: '${AppRoutes.ocrLanguages}?state=picker',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'LanguagePickerSheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '17_ocr_languages',
        title: 'OCR Picker: Downloading',
        subtitle: 'Progress ring and active download state inside picker',
        route: '${AppRoutes.ocrLanguages}?state=pickerDownloading',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'LanguagePickerSheet (Downloading)',
        badge: 'Downloading',
      ),
      GalleryEntry(
        group: '17_ocr_languages',
        title: 'OCR Manager: Downloaded Tab',
        subtitle: 'English bundled + Hindi downloaded with Default badge',
        route: AppRoutes.ocrLanguages,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'OcrLanguageManagerScreen (Downloaded)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '17_ocr_languages',
        title: 'OCR Manager: Available States',
        subtitle: 'Downloading bar, failed Retry, and notDownloaded buttons',
        route: '${AppRoutes.ocrLanguages}?state=availableStates',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'OcrLanguageManagerScreen (Available)',
        badge: 'States',
      ),
      GalleryEntry(
        group: '17_ocr_languages',
        title: 'OCR Manager: Update Available',
        subtitle: 'Amber Update chip on Spanish pack in Downloaded tab',
        route: '${AppRoutes.ocrLanguages}?state=updateAvailable',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'OcrLanguageManagerScreen (Update)',
        badge: 'Update',
      ),
      GalleryEntry(
        group: '17_ocr_languages',
        title: 'OCR Languages: Empty Search',
        subtitle: 'No languages found state for unmatched search query',
        route: '${AppRoutes.ocrLanguages}?state=noResults&q=Klingon',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'OcrLanguageManagerScreen (Empty Search)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '17_ocr_languages',
        title: 'OCR Dialog: Mobile Data Warning',
        subtitle: 'Cancel, Wait for Wi-Fi, Download warning dialog',
        route: '${AppRoutes.ocrLanguages}?state=mobileDataDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'MobileDataDownloadDialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '17_ocr_languages',
        title: 'OCR Dialog: Delete Language',
        subtitle: 'Destructive confirm dialog for deleting downloaded pack',
        route: '${AppRoutes.ocrLanguages}?state=deleteDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'DeleteLanguageDialog',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '18',
    title: '18_themes',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '18_themes',
        title: 'Themes: Light Indigo (Default)',
        subtitle: 'Light mode, 2-col preset grid, disabled AMOLED row',
        route: '${AppRoutes.themes}?mode=light&preset=indigo',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'ThemesScreen (Light Indigo)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '18_themes',
        title: 'Themes: Ocean Selected',
        subtitle: 'Free Ocean preset selected in miniature Home preview',
        route: '${AppRoutes.themes}?mode=light&preset=ocean&draft=ocean',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'ThemesScreen (Ocean)',
        badge: 'Accent',
      ),
      GalleryEntry(
        group: '18_themes',
        title: 'Themes: Pro Preset Draft (Rose)',
        subtitle: 'Premium Rose draft preview ready to gate to Paywall',
        route: '${AppRoutes.themes}?mode=light&preset=indigo&draft=rose',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'ThemesScreen (Pro Gated)',
        badge: 'PRO',
      ),
      GalleryEntry(
        group: '18_themes',
        title: 'Themes: Dark Rose AMOLED',
        subtitle: 'Pure black #000000 canvas + Rose accent + AMOLED switch on',
        route:
            '${AppRoutes.themes}?mode=dark&preset=rose&draft=rose&amoled=true&pro=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'ThemesScreen (Dark AMOLED)',
        badge: 'AMOLED',
      ),
      GalleryEntry(
        group: '18_themes',
        title: 'Themes: Dark Ocean Active',
        subtitle:
            'Derived dark surface #0F1220 with bright Ocean #38BDF8 accent',
        route:
            '${AppRoutes.themes}?mode=dark&preset=ocean&draft=ocean&amoled=false',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'ThemesScreen (Dark Ocean)',
        badge: 'Dark',
      ),
    ],
  ),
  GallerySection(
    number: '19',
    title: '19_qr',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '19_qr',
        title: 'QR Result: Website URL',
        subtitle: 'HTTPS chip, Open Link, Copy, Share actions over QR camera',
        route: '${AppRoutes.camera}?mode=qrScanner&qr=url',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrResultSheet (URL)',
        badge: 'URL',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Result: Wi-Fi Network',
        subtitle: 'WPA2 chip, masked password toggle, Connect & Copy Password',
        route: '${AppRoutes.camera}?mode=qrScanner&qr=wifi',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrResultSheet (Wi-Fi)',
        badge: 'Wi-Fi',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Result: Contact vCard',
        subtitle: 'Initials avatar, phone, email, Add Contact & Call',
        route: '${AppRoutes.camera}?mode=qrScanner&qr=contact',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrResultSheet (Contact)',
        badge: 'Contact',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Result: Plain Text',
        subtitle: 'Scrollable text block with Copy and Share buttons',
        route: '${AppRoutes.camera}?mode=qrScanner&qr=text',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrResultSheet (Text)',
        badge: 'Text',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Scan History: Populated',
        subtitle: '6 seeded scans across URL, Wi-Fi, Contact, and Text',
        route: AppRoutes.qrHistory,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrHistoryScreen (List)',
        badge: 'History',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Scan History: Empty',
        subtitle: 'EmptyState with No scans yet and Scan a QR code CTA',
        route: '${AppRoutes.qrHistory}?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrHistoryScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR History: Clear All Dialog',
        subtitle: 'Destructive ConfirmDialog for clearing scan history',
        route: '${AppRoutes.qrHistory}?state=clearDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrHistoryScreen (Clear Dialog)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR History: Deleted + Undo Toast',
        subtitle: 'Row deleted with floating Undo snackbar',
        route: '${AppRoutes.qrHistory}?state=toastUndo',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrHistoryScreen (Undo Toast)',
        badge: 'Toast',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Generator: Text (Valid)',
        subtitle: 'Text form with 1000-char counter and active QR preview',
        route: '${AppRoutes.qrGenerator}?type=text&prefill=valid',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrGeneratorScreen (Text)',
        badge: 'QR Gen',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Generator: URL Validation Error',
        subtitle: 'Inline helper validation error and disabled Save/Share',
        route: '${AppRoutes.qrGenerator}?type=url&prefill=invalid',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrGeneratorScreen (URL Error)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Generator: Wi-Fi (Valid)',
        subtitle: 'SSID, WPA/WPA2 security chips, password & preview matrix',
        route: '${AppRoutes.qrGenerator}?type=wifi&prefill=valid',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrGeneratorScreen (Wi-Fi)',
        badge: 'Wi-Fi',
      ),
      GalleryEntry(
        group: '19_qr',
        title: 'QR Generator: Contact (Valid)',
        subtitle: 'Full name, phone, email, organisation vCard QR preview',
        route: '${AppRoutes.qrGenerator}?type=contact&prefill=valid',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M14_ocr_languages_themes_qr.md)',
        mockupFrame: 'QrGeneratorScreen (Contact)',
        badge: 'Contact',
      ),
    ],
  ),
  GallerySection(
    number: '20',
    title: '20_signature',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '20_signature',
        title: 'Signature Manager (2 Saved)',
        subtitle: '2 seeded vector signatures with Create & Scan actions',
        route: AppRoutes.signatures,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'SignatureManagerScreen (List)',
        badge: '2 Saved',
      ),
      GalleryEntry(
        group: '20_signature',
        title: 'Signature Manager (Empty)',
        subtitle: 'EmptyState with Create signature action',
        route: '${AppRoutes.signatures}?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'SignatureManagerScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '20_signature',
        title: 'Create Signature Sheet (Empty)',
        subtitle: 'White pad with baseline, Sign here hint, Save disabled',
        route: '${AppRoutes.signatures}?state=padEmpty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'SignaturePadSheet (Empty)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '20_signature',
        title: 'Create Signature Sheet (Drawn)',
        subtitle: 'Drawn cursive signature, Save enabled with default name',
        route: '${AppRoutes.signatures}?state=padDrawn',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'SignaturePadSheet (Drawn)',
        badge: 'Valid',
      ),
      GalleryEntry(
        group: '20_signature',
        title: 'Create Signature Sheet (5-Limit)',
        subtitle: 'Warning InfoBanner when 5 signatures already saved',
        route: '${AppRoutes.signatures}?state=padLimit',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'SignaturePadSheet (Limit)',
        badge: 'Limit',
      ),
      GalleryEntry(
        group: '20_signature',
        title: 'Sign Placement (This page)',
        subtitle: 'Draggable dashed box with corner resize handle',
        route: '${AppRoutes.signPlacement}?state=thisPage',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'SignPlacementScreen (This page)',
        badge: 'Place',
      ),
      GalleryEntry(
        group: '20_signature',
        title: 'Sign Placement (All pages edge)',
        subtitle: 'All pages mode with signature near bottom-right edge',
        route: '${AppRoutes.signPlacement}?state=allPagesEdge',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'SignPlacementScreen (All pages)',
        badge: 'Edge',
      ),
    ],
  ),
  GallerySection(
    number: '21',
    title: '21_annotation',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '21_annotation',
        title: 'Annotate: Pen Tool',
        subtitle: 'Pen tool active with ink palette, slider & sample strokes',
        route: '${AppRoutes.annotate}?tool=pen&state=pen',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'AnnotationEditorScreen (Pen)',
        badge: 'Pen',
      ),
      GalleryEntry(
        group: '21_annotation',
        title: 'Annotate: Highlighter Tool',
        subtitle: 'Yellow default highlighter at 0.35 opacity',
        route: '${AppRoutes.annotate}?tool=highlighter&state=highlighter',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'AnnotationEditorScreen (Highlighter)',
        badge: 'Highlight',
      ),
      GalleryEntry(
        group: '21_annotation',
        title: 'Annotate: Text Dialog',
        subtitle: 'Keyboard-safe TextAnnotationDialog with 0/200 counter',
        route: '${AppRoutes.annotate}?tool=text&state=textDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'TextAnnotationDialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '21_annotation',
        title: 'Annotate: Shapes Tool',
        subtitle: 'Rectangle, Ellipse, Line, Arrow chips with vector shapes',
        route: '${AppRoutes.annotate}?tool=shapes&state=shapes',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'AnnotationEditorScreen (Shapes)',
        badge: 'Shapes',
      ),
      GalleryEntry(
        group: '21_annotation',
        title: 'Annotate: Whiteout Tool',
        subtitle: 'Paper-white scan clean-up stroke over existing ink',
        route: '${AppRoutes.annotate}?tool=whiteout&state=whiteout',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'AnnotationEditorScreen (Whiteout)',
        badge: 'Whiteout',
      ),
      GalleryEntry(
        group: '21_annotation',
        title: 'Annotate: Eraser Tool',
        subtitle: 'Eraser size slider removing hit strokes in one step',
        route: '${AppRoutes.annotate}?tool=eraser&state=eraser',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'AnnotationEditorScreen (Eraser)',
        badge: 'Eraser',
      ),
      GalleryEntry(
        group: '21_annotation',
        title: 'Annotate: Select Text',
        subtitle: 'Dashed bounding box, delete & resize handle around text',
        route: '${AppRoutes.annotate}?tool=select&state=selectText',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'AnnotationEditorScreen (Select)',
        badge: 'Select',
      ),
      GalleryEntry(
        group: '21_annotation',
        title: 'Annotate: Discard Dialog',
        subtitle: 'Destructive ConfirmDialog guarding unsaved edits',
        route: '${AppRoutes.annotate}?tool=pen&state=discardDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'AnnotationEditorScreen (Discard)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '21_annotation',
        title: 'Viewer: Read-Only Overlay',
        subtitle: 'Saved viewer showing strokes, text & signature overlay',
        route: '${AppRoutes.savedViewer}?overlay=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'DocumentOverlay (Viewer)',
        badge: 'Overlay',
      ),
    ],
  ),
  GallerySection(
    number: '22',
    title: '22_watermark',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '22_watermark',
        title: 'Watermark: Default (CONFIDENTIAL)',
        subtitle: 'Diagonal watermark at 30% opacity, page numbers off',
        route: AppRoutes.watermark,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'WatermarkScreen (Default)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '22_watermark',
        title: 'Watermark: Tiled + Page Numbers',
        subtitle: 'Tiled watermark with "Page 3 of 5" bottom-center preview',
        route: '${AppRoutes.watermark}?state=tiledNumbers',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'WatermarkScreen (Tiled + Numbers)',
        badge: 'Tiled',
      ),
      GalleryEntry(
        group: '22_watermark',
        title: 'Watermark: Invalid Text',
        subtitle: 'Empty watermark text disables Apply with helper error',
        route: '${AppRoutes.watermark}?state=invalidText',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'WatermarkScreen (Invalid Text)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '22_watermark',
        title: 'Watermark: Invalid Start Number',
        subtitle: 'Start number 0 disables Apply with range helper error',
        route: '${AppRoutes.watermark}?state=invalidStart',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'WatermarkScreen (Invalid Start)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '22_watermark',
        title: 'Watermark: Applied (Remove)',
        subtitle: 'Previously applied state showing Remove watermark button',
        route: '${AppRoutes.watermark}?state=applied',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'WatermarkScreen (Applied)',
        badge: 'Applied',
      ),
      GalleryEntry(
        group: '22_watermark',
        title: 'Watermark: Remove Dialog',
        subtitle: 'Destructive ConfirmDialog confirming watermark removal',
        route: '${AppRoutes.watermark}?state=removeDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M15_signature_annotation_watermark.md)',
        mockupFrame: 'WatermarkScreen (Remove Dialog)',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '23',
    title: '23_pdf_hub',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '23_pdf_hub',
        title: 'PDF Tools Hub: Default',
        subtitle: 'Search bar and 5 categorized tool sections',
        route: AppRoutes.pdfToolsHub,
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'PdfToolsHubScreen (Default)',
        badge: 'Hub',
      ),
      GalleryEntry(
        group: '23_pdf_hub',
        title: 'PDF Tools Hub: Search Result',
        subtitle: 'Filtered to matching tool tiles for "merge"',
        route: '${AppRoutes.pdfToolsHub}?q=merge',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'PdfToolsHubScreen (Search)',
        badge: 'Search',
      ),
      GalleryEntry(
        group: '23_pdf_hub',
        title: 'PDF Tools Hub: No Results',
        subtitle: 'EmptyState shown when query matches no tools',
        route: '${AppRoutes.pdfToolsHub}?q=xyz',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'PdfToolsHubScreen (Empty)',
        badge: 'Empty',
      ),
    ],
  ),
  GallerySection(
    number: '24',
    title: '24_pdf_organize',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Merge PDFs: 3 Files (Valid)',
        subtitle: 'Reorderable PDF list, live summary, .pdf name field',
        route: '${AppRoutes.mergePdf}?state=valid3',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'MergePdfScreen (Valid)',
        badge: 'Merge',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Merge PDFs: 1 File (Disabled)',
        subtitle: 'Shows "Add at least 2 PDFs" above disabled Merge CTA',
        route: '${AppRoutes.mergePdf}?state=single',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'MergePdfScreen (1 File)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Merge PDFs: Locked File',
        subtitle: 'Encrypted PDF shows Locked chip and blocks Merge',
        route: '${AppRoutes.mergePdf}?state=locked',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'MergePdfScreen (Locked)',
        badge: 'Locked',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Split PDF: Ranges (Valid)',
        subtitle: '3 output ranges with live output filename preview',
        route: '${AppRoutes.splitPdf}?state=rangesValid',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'SplitPdfScreen (Ranges)',
        badge: 'Split',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Split PDF: Ranges Error',
        subtitle: 'Shows "Page 15 is out of range (1-12)" and disables CTA',
        route: '${AppRoutes.splitPdf}?state=rangesError',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'SplitPdfScreen (Error)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Split PDF: Every N Pages',
        subtitle: 'Numeric stepper with live output file count',
        route: '${AppRoutes.splitPdf}?state=everyN',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'SplitPdfScreen (Every N)',
        badge: 'Every N',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Split PDF: Pick Pages',
        subtitle: '3-column selectable page grid with Select all & Clear',
        route: '${AppRoutes.splitPdf}?state=pickPages',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'SplitPdfScreen (Pick)',
        badge: 'Pick',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Rotate / Delete: 2 Selected, 1 Deleted',
        subtitle: '3-column rotatable grid, dimmed deleted card with Restore',
        route: '${AppRoutes.pdfPages}?state=edited',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'RotateDeletePagesScreen (Edited)',
        badge: 'Pages',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Rotate / Delete: Delete All Guard',
        subtitle: 'Remaining page guard keeping at least one page active',
        route: '${AppRoutes.pdfPages}?state=edited',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'RotateDeletePagesScreen (Guard)',
        badge: 'Guard',
      ),
      GalleryEntry(
        group: '24_pdf_organize',
        title: 'Rotate / Delete: Discard Dialog',
        subtitle: 'Destructive ConfirmDialog when closing with unsaved edits',
        route: '${AppRoutes.pdfPages}?state=discardDialog',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'RotateDeletePagesScreen (Discard)',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '25',
    title: '25_pdf_optimize',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Compress PDF: Recommended',
        subtitle: 'Recommended preset with 45% savings preview',
        route: '${AppRoutes.compressPdf}?state=recommended',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'CompressPdfScreen (Recommended)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Compress PDF: Maximum Warning',
        subtitle: 'Maximum preset showing "Images may look softer"',
        route: '${AppRoutes.compressPdf}?state=maximum',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'CompressPdfScreen (Maximum)',
        badge: 'Warning',
      ),
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Compress PDF: Already Optimised',
        subtitle: '0.9 MB file with Light preset and InfoBanner',
        route: '${AppRoutes.compressPdf}?state=alreadyOptimized',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'CompressPdfScreen (Optimised)',
        badge: 'Info',
      ),
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Page Size: A4 Default',
        subtitle: 'Live vector preview with A4 preset, Fit, Small margin',
        route: '${AppRoutes.pdfPageSize}?state=a4',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'PageSizeScreen (A4)',
        badge: 'Size',
      ),
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Page Size: Custom Validation Error',
        subtitle: 'Custom 20 mm width shows range error and disables CTA',
        route: '${AppRoutes.pdfPageSize}?state=customError',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'PageSizeScreen (Custom Error)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Add Password: SetPasswordDialog',
        subtitle: 'Protect PDF dialog with password strength meter',
        route: '${AppRoutes.pdfToolsHub}?gallery=addPass',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'SetPasswordDialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Unlock PDF: Empty Dialog',
        subtitle: 'Password prompt for encrypted PDF',
        route: '${AppRoutes.pdfToolsHub}?gallery=unlockEmpty',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'UnlockDialog (Empty)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Unlock PDF: Wrong Password Error',
        subtitle: 'Displays "Incorrect password. Try again." error',
        route: '${AppRoutes.pdfToolsHub}?gallery=unlockError',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'UnlockDialog (Error)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '25_pdf_optimize',
        title: 'Unlock PDF: Not Protected Info',
        subtitle: 'Info dialog when PDF is not password protected',
        route: '${AppRoutes.pdfToolsHub}?gallery=notProtected',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'AppDialog (Not Protected)',
        badge: 'Info',
      ),
    ],
  ),
  GallerySection(
    number: '26',
    title: '26_pdf_create',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Images to PDF: 6 Images',
        subtitle: 'Reorderable 6-image list, quality chips, live size',
        route: '${AppRoutes.imagesToPdf}?state=seeded6',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'ImagesToPdfScreen (Seeded)',
        badge: 'Create',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Images to PDF: Empty (Disabled)',
        subtitle: '0 images shows "Add at least 1 image" above disabled CTA',
        route: '${AppRoutes.imagesToPdf}?state=empty',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'ImagesToPdfScreen (Empty)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Image Picker Sheet: 4 Selected',
        subtitle: '3-column mock gallery with numbered selection badges',
        route: '${AppRoutes.pdfToolsHub}?gallery=imagePicker4',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'ImagePickerSheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Text to PDF: About 3 Pages',
        subtitle: 'Seeded text with first-page paper preview and estimate',
        route: '${AppRoutes.textToPdf}?state=seeded',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'TextToPdfScreen (Seeded)',
        badge: 'Create',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Text to PDF: Empty (Disabled)',
        subtitle: 'Empty text shows "Enter some text" and disables CTA',
        route: '${AppRoutes.textToPdf}?state=empty',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'TextToPdfScreen (Empty)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'ZIP Export Sheet',
        subtitle: 'JPG/PNG/Original PDF archive options with estimates',
        route: '${AppRoutes.pdfToolsHub}?gallery=zipSheet',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'ZipExportSheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Add Images: Insert Dialog (Error)',
        subtitle: 'After page 99 shows "Enter a page from 1 to 6" error',
        route: '${AppRoutes.pdfToolsHub}?gallery=insertError',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'InsertImagesDialog (Error)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'PDF Source Picker: Single',
        subtitle: 'Searchable list with encrypted Locked chip',
        route: '${AppRoutes.pdfToolsHub}?gallery=pickerSingle',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'PdfSourcePickerSheet (Single)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'PDF Source Picker: Multi (Add More)',
        subtitle: 'Checkboxes with already-selected PDF disabled',
        route: '${AppRoutes.pdfToolsHub}?gallery=pickerMulti',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'PdfSourcePickerSheet (Multi)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Share via Google Drive Link Sheet',
        subtitle: 'Privacy-first Drive-only sharing info sheet',
        route: '${AppRoutes.pdfToolsHub}?gallery=driveLink',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'GoogleDriveLinkSheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Tool Result: Split (3 Files)',
        subtitle: 'Multi-file result view listing created PDF filenames',
        route: '${AppRoutes.pdfToolsHub}?gallery=resultSplit',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'ToolResultScreen (Split)',
        badge: 'Result',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Tool Result: Compress (Saved 44%)',
        subtitle: 'Single-file result with compression savings summary',
        route: '${AppRoutes.pdfToolsHub}?gallery=resultCompress',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'ToolResultScreen (Compress)',
        badge: 'Result',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Job Failure Dialog',
        subtitle: 'Storage failure dialog with Close and Try again',
        route: '${AppRoutes.pdfToolsHub}?gallery=jobFailed',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'JobFailedDialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '26_pdf_create',
        title: 'Job Progress Dialog (62%)',
        subtitle: 'Linear progress bar at 62% with Cancel action',
        route: '${AppRoutes.pdfToolsHub}?gallery=jobProgress62',
        mockupFolder: 'No mockup (design spec: docs/design_specs/M16_pdf_tools.md)',
        mockupFrame: 'JobProgressDialog',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '27',
    title: '27_tags',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '27_tags',
        title: 'Manage Tags (Seeded 6)',
        subtitle: 'All 6 seeded tags with live document counts',
        route: AppRoutes.manageTags,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'ManageTagsScreen',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'Manage Tags (Empty)',
        subtitle: 'Empty state with Create tag primary action',
        route: '${AppRoutes.manageTags}?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'ManageTagsScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'New Tag Sheet',
        subtitle: 'Create tag sheet with 8 colour swatches and live chip preview',
        route: '${AppRoutes.manageTags}?state=create',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'TagEditorSheet (Create)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'Edit Tag Sheet',
        subtitle: 'Edit existing tag name and colour',
        route: '${AppRoutes.manageTags}?state=edit',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'TagEditorSheet (Edit)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'New Tag Validation Error',
        subtitle: 'Duplicate or invalid character helper error in tag editor',
        route: '${AppRoutes.manageTags}?state=createError',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'TagEditorSheet (Error)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'Delete Tag Confirmation',
        subtitle: 'Destructive confirmation showing affected document count',
        route: '${AppRoutes.manageTags}?state=deleteDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'DeleteTagDialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'Tag Picker (Single Document)',
        subtitle: 'Single-doc tag assignment sheet with Apply button',
        route: '${AppRoutes.home}?state=tagPickerSingle',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'TagPickerSheet (Single)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'Tag Picker (Multi-Select Tri-State)',
        subtitle: 'Tri-state checkboxes (checked, indeterminate, unchecked)',
        route: '${AppRoutes.home}?state=tagPickerMulti',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'TagPickerSheet (Tri-State)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'Tag Picker Search Filtered',
        subtitle: 'Search "Tax" filtering existing tags with quick-create row',
        route: '${AppRoutes.home}?state=tagPickerSearch',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'TagPickerSheet (Search)',
        badge: 'Search',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'Home Document Cards with Tag Chips',
        subtitle: 'Home showing tag filter row and tag chips on document cards',
        route: '${AppRoutes.home}?tags=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (Tags Enabled)',
        badge: 'Home',
      ),
      GalleryEntry(
        group: '27_tags',
        title: 'Home Filtered by Invoice Tag',
        subtitle: 'Selected Invoice tag chip filtering Home documents',
        route: '${AppRoutes.home}?tags=true&filterTag=tag_invoice',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (Filtered by Tag)',
        badge: 'Filter',
      ),
    ],
  ),
  GallerySection(
    number: '28',
    title: '28_favourites_details',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '28_favourites_details',
        title: 'Favourites Screen',
        subtitle: 'Starred documents sorted by modified date with star toggle',
        route: AppRoutes.favourites,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'FavouritesScreen',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '28_favourites_details',
        title: 'Favourites (Empty State)',
        subtitle: 'Empty favourites view with Go to documents CTA',
        route: '${AppRoutes.favourites}?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'FavouritesScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '28_favourites_details',
        title: 'Favourites Selection Mode',
        subtitle: 'Multi-select top and bottom action bar inside Favourites',
        route: '${AppRoutes.favourites}?state=selecting',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'FavouritesScreen (Selecting)',
        badge: 'Selecting',
      ),
      GalleryEntry(
        group: '28_favourites_details',
        title: 'All Documents Screen',
        subtitle: 'Full library view across root and all folders',
        route: AppRoutes.allDocuments,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'AllDocumentsScreen',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '28_favourites_details',
        title: 'Document Details Sheet',
        subtitle: 'Grouped General, Dates, Location, Status, and Tags metadata',
        route: '${AppRoutes.home}?state=details',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'LibraryDocumentDetailsSheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '28_favourites_details',
        title: 'Document Options with Edit Tags & Details',
        subtitle: 'Single-document options sheet showing new Edit tags and Details rows',
        route: '${AppRoutes.home}?state=docOptions',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'DocumentOptionsSheet',
        badge: 'Sheet',
      ),
    ],
  ),
  GallerySection(
    number: '29',
    title: '29_settings_screens',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '29_settings_screens',
        title: 'PDF Settings Screen',
        subtitle: 'Default page size, orientation, margins, quality, searchable switch',
        route: AppRoutes.pdfSettings,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'PdfSettingsScreen',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'Saved Emails (Seeded 2)',
        subtitle: 'Default accounts@example.com chip, swipe and delete icon',
        route: AppRoutes.savedEmails,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'SavedEmailsScreen',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'Saved Emails (Empty)',
        subtitle: 'Empty saved email addresses state with Add email button',
        route: '${AppRoutes.savedEmails}?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'SavedEmailsScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'Add Email Dialog',
        subtitle: 'Email address validation dialog opened on Saved Emails',
        route: '${AppRoutes.savedEmails}?state=add',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'AddEmailDialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'Saved Emails (Max 10 Reached)',
        subtitle: 'Info banner and disabled Add button at 10 saved addresses',
        route: '${AppRoutes.savedEmails}?state=full',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'SavedEmailsScreen (Full)',
        badge: 'Limit',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'To Email Sheet',
        subtitle: 'Recipient radio list, PDF/JPG format chips, Send button',
        route: '${AppRoutes.home}?state=toEmail',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'ToEmailSheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'To Email Sheet (>20 MB Warning)',
        subtitle: 'Warning banner shown when attachment exceeds 20 MB',
        route: '${AppRoutes.home}?state=toEmailLarge',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'ToEmailSheet (Warning)',
        badge: 'Warning',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'App Language (Full List)',
        subtitle: '14 app languages with native and English labels',
        route: AppRoutes.appLanguage,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'AppLanguageScreen',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'App Language (Search "Hindi")',
        subtitle: 'Filtered language row showing हिन्दी / Hindi',
        route: '${AppRoutes.appLanguage}?q=Hindi',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'AppLanguageScreen (Filtered)',
        badge: 'Search',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'App Language (No Matches)',
        subtitle: 'Empty state when language search has zero results',
        route: '${AppRoutes.appLanguage}?q=Klingon',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'AppLanguageScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '29_settings_screens',
        title: 'Settings Live Sub-Screen Values',
        subtitle: 'Settings showing A4, Auto select, and 2 saved live values',
        route: AppRoutes.settings,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'SettingsScreen (Live Values)',
        badge: 'Settings',
      ),
    ],
  ),
  GallerySection(
    number: '30',
    title: '30_home_sections',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '30_home_sections',
        title: 'Home (Default with Tools Shortcut)',
        subtitle: 'Banner, Tools shortcut row, Folders, and Documents',
        route: AppRoutes.home,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (Default)',
        badge: 'Default',
      ),
      GalleryEntry(
        group: '30_home_sections',
        title: 'Home (Tools Shortcut Off)',
        subtitle: 'Quick Tools strip hidden when toolsShortcut is false',
        route: '${AppRoutes.home}?tools=false',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (No Tools)',
        badge: 'Toggle',
      ),
      GalleryEntry(
        group: '30_home_sections',
        title: 'Home (Tags On)',
        subtitle: 'Horizontal Tags filter strip visible above Folders',
        route: '${AppRoutes.home}?tags=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (Tags On)',
        badge: 'Tags',
      ),
      GalleryEntry(
        group: '30_home_sections',
        title: 'Home (Tags + Favourites On)',
        subtitle: 'Favourites carousel visible below Tags when both enabled',
        route: '${AppRoutes.home}?tags=true&favs=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (Tags + Favourites)',
        badge: 'Favourites',
      ),
      GalleryEntry(
        group: '30_home_sections',
        title: 'Home (Recent Documents Hidden)',
        subtitle: 'Hint card with Show recent documents button when recentDocuments is off',
        route: '${AppRoutes.home}?recent=false',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (Recent Hidden)',
        badge: 'Hidden',
      ),
      GalleryEntry(
        group: '30_home_sections',
        title: 'Home (Recent Capped at 3)',
        subtitle: 'Showing 3 of 7 documents · View all footer link',
        route: '${AppRoutes.home}?limit=3',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (Capped)',
        badge: 'Limit',
      ),
      GalleryEntry(
        group: '30_home_sections',
        title: 'Home (All Sections Enabled)',
        subtitle: 'Banner, Tools, Tags, Favourites, Folders, and Documents together',
        route: '${AppRoutes.home}?tags=true&favs=true&tools=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (All Sections)',
        badge: 'Full',
      ),
      GalleryEntry(
        group: '30_home_sections',
        title: 'Home (Minimal Sections)',
        subtitle: 'Tools off, Tags off, Recent hidden — only Banner and Folders',
        route: '${AppRoutes.home}?tools=false&tags=false&recent=false',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M17_library_organisation_and_settings_screens.md)',
        mockupFrame: 'HomeScreen (Minimal)',
        badge: 'Minimal',
      ),
    ],
  ),
  GallerySection(
    number: '31',
    title: '31_app_lock',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '31_app_lock',
        title: 'App Lock Settings (Off)',
        subtitle: 'Hero card explaining device-only PIN + App lock switch',
        route: AppRoutes.appLockSettings,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'AppLockSettingsScreen (Off)',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'App Lock Settings (On & Biometric)',
        subtitle: 'Enabled switches, Change PIN, timeout, privacy preview, count',
        route: '${AppRoutes.appLockSettings}?gallery=enabled',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'AppLockSettingsScreen (Enabled)',
        badge: 'Enabled',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'App Lock Settings (Biometric Unavailable)',
        subtitle: 'Disabled biometric switch showing enrollment hint message',
        route: '${AppRoutes.appLockSettings}?gallery=bioUnavailable',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'AppLockSettingsScreen (No Biometric)',
        badge: 'Disabled',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'PIN Setup: Create (3 Digits)',
        subtitle: '3 filled dots and disabled Continue button',
        route: '${AppRoutes.pinSetup}?gallery=create3',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'PinSetupScreen (Create)',
        badge: 'Setup',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'PIN Setup: Confirm',
        subtitle: 'Second-step confirmation prompt with Confirm CTA',
        route: '${AppRoutes.pinSetup}?gallery=confirm',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'PinSetupScreen (Confirm)',
        badge: 'Setup',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'PIN Setup: Mismatch Error',
        subtitle: 'Destructive mismatch helper text on confirm step',
        route: '${AppRoutes.pinSetup}?gallery=mismatch',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'PinSetupScreen (Mismatch)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'PIN Setup: Too Easy Error',
        subtitle: 'Guessability rule error for common/sequential PINs',
        route: '${AppRoutes.pinSetup}?gallery=tooEasy',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'PinSetupScreen (Too Easy)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Lock Screen (2 Digits Entered)',
        subtitle: 'Doc Scanner locked with 2 filled PIN dots',
        route: '${AppRoutes.lock}?gallery=twoDigits',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'LockScreen (Default)',
        badge: 'Lock',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Lock Screen (2 Attempts Left)',
        subtitle: 'Wrong PIN warning with remaining attempts counter',
        route: '${AppRoutes.lock}?gallery=wrongAttempt',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'LockScreen (Attempts Warning)',
        badge: 'Warning',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Lock Screen (Lockout 0:30)',
        subtitle: 'Keypad disabled with frozen 0:30 countdown message',
        route: '${AppRoutes.lock}?gallery=lockout',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'LockScreen (Lockout)',
        badge: 'Lockout',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Lock Screen (With Biometric)',
        subtitle: 'Fingerprint button shown in bottom-left keypad slot',
        route: '${AppRoutes.lock}?gallery=biometric',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'LockScreen (Biometric)',
        badge: 'Biometric',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Forgot PIN Sheet (Signed In)',
        subtitle: 'Confirm with Google recovery option when signed in',
        route: '/dev/system-preview?type=forgotSignedIn',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'ForgotPinSheet (Signed In)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Forgot PIN Sheet (Signed Out)',
        subtitle: 'Warning banner about device reinstall when signed out',
        route: '/dev/system-preview?type=forgotSignedOut',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'ForgotPinSheet (Signed Out)',
        badge: 'Warning',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Turn Off App Lock Dialog',
        subtitle: 'Destructive confirm dialog explaining locked docs stay locked',
        route: '${AppRoutes.appLockSettings}?state=turnOffDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'ConfirmDialog (Turn Off)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Auto-Lock Timeout Dialog',
        subtitle: 'RadioDialog with Immediately, 1m, 5m, and 15m options',
        route: '${AppRoutes.appLockSettings}?state=timeoutDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'RadioDialog (Timeout)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Home with Locked Document Placeholder',
        subtitle: 'Locked document card hiding page thumbnail when PIN is set',
        route: '${AppRoutes.home}?lockPreview=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'HomeScreen (Locked Doc)',
        badge: 'Locked',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Document Options Sheet (Unlock)',
        subtitle: 'Options sheet showing Unlock document row for locked scan',
        route: '/dev/system-preview?type=unlockDocOptions',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'DocumentOptionsSheet (Unlock)',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Set Up App Lock First Dialog',
        subtitle: 'Prompt shown when locking a document without a PIN',
        route: '/dev/system-preview?type=setAppLockDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'ConfirmDialog (Setup Required)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Document Unlock Gate',
        subtitle: 'Document-specific PIN prompt showing target document title',
        route: '${AppRoutes.lock}?gallery=docGate',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'LockScreen (Document Gate)',
        badge: 'Gate',
      ),
      GalleryEntry(
        group: '31_app_lock',
        title: 'Privacy Cover',
        subtitle: 'Blank canvas with AppLogo shown in recent apps switcher',
        route: '${AppRoutes.lock}?gallery=privacyCover',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'PrivacyCover',
        badge: 'Cover',
      ),
    ],
  ),
  GallerySection(
    number: '32',
    title: '32_system_states',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '32_system_states',
        title: 'Home Offline Banner',
        subtitle: 'Slim warning ConnectivityBanner shown under Home top bar',
        route: '${AppRoutes.home}?offline=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'HomeScreen (Offline)',
        badge: 'Offline',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'No Internet View',
        subtitle: 'Full-page offline state with Try again spinner CTA',
        route: '/dev/system-preview?type=noInternet',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'NoInternetView',
        badge: 'Offline',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Generic Error View',
        subtitle: 'AppErrorView with error code, Try again, and Copy details',
        route: '/dev/system-preview?type=error',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'AppErrorView',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: '32_system_states: error from failure (storage full)',
        subtitle: 'AppErrorView.fromFailure(storageFull) via debug state param',
        route: '/dev/system-preview?type=error&state=storageFullFailure',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'AppErrorView.fromFailure',
        badge: 'Failure',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Not Found Screen',
        subtitle: 'Router errorBuilder fallback for unknown links',
        route: '/unknown-link-preview',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'NotFoundScreen',
        badge: '404',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Document Not Found View',
        subtitle: 'Missing document view returned by resolveDocument',
        route: '${AppRoutes.pageManager}?id=missing_doc_999',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'DocumentNotFoundView',
        badge: 'Missing',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Camera Permission Denied',
        subtitle: 'Allow camera CTA and Import from gallery fallback',
        route: '${AppRoutes.camera}?perm=denied',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'PermissionDeniedView (Camera)',
        badge: 'Permission',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Camera Permission Permanently Denied',
        subtitle: 'Open Settings CTA for permanently denied camera permission',
        route: '${AppRoutes.camera}?perm=permanent',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'PermissionDeniedView (Permanent)',
        badge: 'Permission',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Low Storage Dialog (120 MB Shortfall)',
        subtitle: 'Insufficient storage dialog blocking export/job/restore',
        route: '/dev/system-preview?type=lowStorage',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'LowStorageDialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Home Skeleton',
        subtitle: 'Shimmer placeholder matching Home search, banner, folders, docs',
        route: '${AppRoutes.home}?loading=true',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'HomeSkeleton',
        badge: 'Loading',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Document List Skeleton',
        subtitle: 'Shimmer placeholder list of document cards',
        route: '/dev/system-preview?type=docListSkeleton',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'DocumentListSkeleton',
        badge: 'Loading',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Page Grid Skeleton',
        subtitle: 'Shimmer placeholder grid for multi-page managers',
        route: '/dev/system-preview?type=pageGridSkeleton',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'PageGridSkeleton',
        badge: 'Loading',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Backup and Sync Offline',
        subtitle: 'ConnectivityBanner visible under Backup & Sync top bar',
        route: '/dev/system-preview?type=offlineBackup',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'BackupSyncScreen (Offline)',
        badge: 'Offline',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'OCR Language Manager Offline',
        subtitle: 'ConnectivityBanner visible under OCR Languages top bar',
        route: '/dev/system-preview?type=offlineOcr',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'OcrLanguageManagerScreen (Offline)',
        badge: 'Offline',
      ),
      GalleryEntry(
        group: '32_system_states',
        title: 'Document Load Error',
        subtitle: 'Saved viewer damaged-file state with Close action',
        route: '${AppRoutes.savedViewer}?state=loadError',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M18_app_lock_and_system_states.md)',
        mockupFrame: 'SavedDocumentViewerScreen (Error)',
        badge: 'Error',
      ),
    ],
  ),
  GallerySection(
    number: '33',
    title: '33_help_support',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '33_help_support',
        title: 'Help & FAQ: Default',
        subtitle: '18 FAQ entries across 7 categories with search bar',
        route: AppRoutes.help,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'HelpScreen (Default)',
        badge: 'Help',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Help & FAQ: Expanded Answer',
        subtitle: 'First FAQ item expanded in place',
        route: '${AppRoutes.help}?open=faq_where_stored',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'HelpScreen (Expanded)',
        badge: 'Open',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Help & FAQ: Search Results',
        subtitle: 'Query "backup" with highlighted matches and answer count',
        route: '${AppRoutes.help}?q=backup',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'HelpScreen (Search)',
        badge: 'Search',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Help & FAQ: No Results',
        subtitle: 'EmptyState with Contact us CTA',
        route: '${AppRoutes.help}?q=zzzzunknown',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'HelpScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Help & FAQ: Category Filtered',
        subtitle: 'Filtered to Security category chip',
        route: '${AppRoutes.help}?category=security',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'HelpScreen (Category)',
        badge: 'Filter',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Feedback: Empty (Send Disabled)',
        subtitle: 'Contact us form with disabled Send CTA and reason',
        route: AppRoutes.feedback,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'FeedbackScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Feedback: Valid Form',
        subtitle: 'Valid message + optional email, Send feedback enabled',
        route: '${AppRoutes.feedback}?state=valid',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'FeedbackScreen (Valid)',
        badge: 'Valid',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Feedback: Invalid Email',
        subtitle: 'Optional email validation error shown inline',
        route: '${AppRoutes.feedback}?state=invalidEmail',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'FeedbackScreen (Invalid Email)',
        badge: 'Error',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Feedback: Diagnostics Expanded',
        subtitle: 'Shows the 5 device & app diagnostics lines',
        route: '${AppRoutes.feedback}?state=diagnostics',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'FeedbackScreen (Diagnostics)',
        badge: 'Info',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Feedback: Discard Dialog',
        subtitle: 'ConfirmDialog shown when leaving with typed text',
        route: '${AppRoutes.feedback}?state=discardDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'ConfirmDialog (Discard)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '33_help_support',
        title: 'Rate App Dialog',
        subtitle: 'Play-compliant rating prompt without star pre-filter',
        route: '/dev/rate-preview',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'RateAppDialog',
        badge: 'Dialog',
      ),
    ],
  ),
  GallerySection(
    number: '34',
    title: '34_about_legal',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '34_about_legal',
        title: 'About Doc Scanner',
        subtitle: 'AppLogo, AppConfig version, privacy card & legal links',
        route: AppRoutes.about,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'AboutScreen',
        badge: 'About',
      ),
      GalleryEntry(
        group: '34_about_legal',
        title: 'Privacy Policy (Draft)',
        subtitle: 'Warning Draft notice banner + SelectableText sections',
        route: AppRoutes.privacy,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'LegalScreen (Privacy)',
        badge: 'Draft',
      ),
      GalleryEntry(
        group: '34_about_legal',
        title: 'Terms of Use (Draft)',
        subtitle: 'Warning Draft notice banner + SelectableText terms',
        route: AppRoutes.terms,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'LegalScreen (Terms)',
        badge: 'Draft',
      ),
    ],
  ),
  GallerySection(
    number: '35',
    title: '35_storage_account',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '35_storage_account',
        title: 'Storage: Default',
        subtitle: 'Stacked category bar, legend, and management actions',
        route: AppRoutes.storage,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'StorageScreen (Default)',
        badge: 'Storage',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Storage: Low Space Warning',
        subtitle: 'Warning InfoBanner when free space < 500 MB',
        route: '${AppRoutes.storage}?state=lowSpace',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'StorageScreen (Low Space)',
        badge: 'Warning',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Storage: Empty (Zero Usage)',
        subtitle: 'Zero total renders empty bar without errors',
        route: '${AppRoutes.storage}?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'StorageScreen (Zero)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Storage: Clear Cache Dialog',
        subtitle: 'ConfirmDialog before clearing temporary cache',
        route: '${AppRoutes.storage}?state=clearDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'ConfirmDialog (Clear Cache)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Account: Signed In (Free)',
        subtitle: 'User card with Free chip, Backup, Sign out & Danger zone',
        route: AppRoutes.account,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'AccountScreen (Free)',
        badge: 'Account',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Account: Signed In (Pro)',
        subtitle: 'User card with Pro plan chip',
        route: '${AppRoutes.account}?state=pro',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'AccountScreen (Pro)',
        badge: 'Pro',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Account: Signed Out',
        subtitle: 'Centered sign-in card with Continue with Google',
        route: '${AppRoutes.account}?state=signedOut',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'AccountScreen (Signed Out)',
        badge: 'Signed Out',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Account: Sign Out Dialog',
        subtitle: 'ConfirmDialog before signing out',
        route: '${AppRoutes.account}?state=signOutDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'ConfirmDialog (Sign Out)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Delete Account: Initial (Disabled)',
        subtitle: 'Delete button disabled until acknowledged and confirmed',
        route: AppRoutes.deleteAccount,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'DeleteAccountScreen (Initial)',
        badge: 'Disabled',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Delete Account: Ready (Pro Warning)',
        subtitle: 'Pro subscription warning, confirmed chip & enabled CTA',
        route: '${AppRoutes.deleteAccount}?state=ready',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'DeleteAccountScreen (Ready)',
        badge: 'Ready',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Delete Account: Confirmation Dialog',
        subtitle: 'Final destructive confirmation before deletion',
        route: '${AppRoutes.deleteAccount}?state=confirmDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'ConfirmDialog (Delete Account)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Delete Account: Progress (Step 2)',
        subtitle: 'Non-dismissable step progress dialog (frozen)',
        route: '${AppRoutes.deleteAccount}?state=progress',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'DeleteProgressDialog (Running)',
        badge: 'Progress',
      ),
      GalleryEntry(
        group: '35_storage_account',
        title: 'Delete Account: Failed (Step 2)',
        subtitle: 'Failed step with Retry and Close actions',
        route: '${AppRoutes.deleteAccount}?state=failed',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M19_support_legal_storage_account.md)',
        mockupFrame: 'DeleteProgressDialog (Failed)',
        badge: 'Failed',
      ),
    ],
  ),
  GallerySection(
    number: '36',
    title: '36_local_backup_import_export',
    items: <GalleryEntry>[
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Populated',
        subtitle: 'Status card, device-only banner, retention and 3 backups',
        route: AppRoutes.localBackup,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'LocalBackupScreen (Populated)',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Empty',
        subtitle: 'Empty saved backups state below schedule controls',
        route: '${AppRoutes.localBackup}?state=empty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'LocalBackupScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Auto Daily',
        subtitle: 'Schedule subtitle explaining in-app backup cadence',
        route: '${AppRoutes.localBackup}?state=autoDaily',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'LocalBackupScreen (Auto Daily)',
        badge: 'Daily',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Frequency Dialog',
        subtitle: 'RadioDialog choosing Off, Daily, Weekly or Monthly',
        route: '${AppRoutes.localBackup}?state=frequencyDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'RadioDialog (Frequency)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Keep Count Dialog',
        subtitle: 'RadioDialog selecting 3, 5 or 10 retained backups',
        route: '${AppRoutes.localBackup}?state=keepDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'RadioDialog (Keep Last)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Restore Confirm',
        subtitle: 'Non-destructive ConfirmDialog explaining merge restore',
        route: '${AppRoutes.localBackup}?state=restoreConfirm',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'ConfirmDialog (Restore)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Low Storage Block',
        subtitle: 'LowStorageDialog blocking restore below 50 MB reserve',
        route: '${AppRoutes.localBackup}?state=lowStorage',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'LowStorageDialog',
        badge: 'Warning',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Delete Confirm',
        subtitle: 'Destructive ConfirmDialog deleting local archive',
        route: '${AppRoutes.localBackup}?state=deleteConfirm',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'ConfirmDialog (Delete)',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Local Backup: Created Result',
        subtitle: 'ToolResultScreen displaying saved .dsbak filename',
        route: '${AppRoutes.localBackup}?state=result',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'ToolResultScreen (Backup)',
        badge: 'Result',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Import & Export Hub',
        subtitle: 'Import files/gallery and Export all documents as ZIP',
        route: AppRoutes.importExport,
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'DocumentImportExportScreen',
        badge: 'Screen',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Import & Export: No Documents',
        subtitle: 'ZIP export tile disabled when library is empty',
        route: '${AppRoutes.importExport}?state=emptyDocs',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'DocumentImportExportScreen (Empty)',
        badge: 'Empty',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Import File Picker Sheet',
        subtitle: 'Multi-select mock files with size & invalid examples',
        route: '${AppRoutes.importExport}?state=filePicker',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'ImportPickerSheet',
        badge: 'Sheet',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Import Batch Summary Dialog',
        subtitle: '2 accepted and 3 skipped files with failure reasons',
        route: '${AppRoutes.importExport}?state=summaryDialog',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'ImportSummaryDialog',
        badge: 'Dialog',
      ),
      GalleryEntry(
        group: '36_local_backup_import_export',
        title: 'Import Gallery: Empty',
        subtitle: 'ImagePickerSheet showing "No images found" state',
        route: '${AppRoutes.importExport}?state=galleryEmpty',
        mockupFolder:
            'No mockup (design spec: docs/design_specs/M20_ui_audit_and_freeze.md)',
        mockupFrame: 'ImagePickerSheet (Empty)',
        badge: 'Empty',
      ),
    ],
  ),
];

/// Flat list of every gallery entry for automated testing and auditing.
final List<GalleryEntry> kGalleryEntries = <GalleryEntry>[
  for (final GallerySection section in kGallerySections) ...section.items,
];
