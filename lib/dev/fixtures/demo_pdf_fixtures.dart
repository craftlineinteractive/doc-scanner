import '../../features/export/application/export_options_provider.dart';
import '../../features/export/domain/export_format.dart';
import '../../features/export/domain/export_job.dart';
import '../../features/export/domain/export_options.dart';
import '../../features/pdf_tools/domain/images_to_pdf_spec.dart';
import '../../features/pdf_tools/domain/pdf_page_content.dart';
import '../../features/pdf_tools/domain/pdf_password_checker.dart';
import '../../features/pdf_tools/domain/pdf_source.dart';
import '../../features/pdf_tools/domain/pdf_tools_repository.dart';
import '../../features/pdf_tools/domain/tool_job.dart';

/// Demo 6-page corporate PDF report matching Frame 1 & Frame 3 specs.
class DemoPdfDocument {
  DemoPdfDocument._();

  static const String docId = 'pdf_annual_report';
  static const String fileName = 'Annual_Report_2026_Q3.pdf';
  static const String baseName = 'Annual_Report_2026_Q3';

  static const List<PdfPageContent> pages = <PdfPageContent>[
    PdfPageContent(
      pageNumber: 1,
      title: 'Financial Highlights',
      tag: 'AUDITED',
      hasChart: true,
      growthLabel: 'Revenue Growth YoY',
      growthValue: '+28.4%',
      metrics: <String, String>{
        'Operating Margin': '\$4,821,900',
        'EBITDA Conversion': '32.8%',
        'CapEx Allocations': '\$1,240,000',
      },
      paragraphs: <String>[
        'During the fiscal period, the company consolidated its core balance '
            'sheet across digital assets. We achieved record performance in our '
            'Financial Year 2026 forecast models.',
        'Operating expenses decreased by 8.4% through systematic document '
            'pipeline automation. Key operational workflows remain compliant '
            'across ISO 27001 standards.',
      ],
    ),
    PdfPageContent(
      pageNumber: 2,
      title: 'Corporate Governance',
      tag: 'PAGE 2',
      metrics: <String, String>{
        'Board Independence': '85%',
        'Audit Frequency': 'Quarterly',
        'Risk Oversight Score': '98/100',
      },
      paragraphs: <String>[
        'Our executive leadership maintains strong adherence to global enterprise '
            'compliance standards and continuous stakeholder reporting.',
        'Independent risk audits are conducted quarterly to verify zero data leakage '
            'across localized on-device processing and edge recognition engines.',
      ],
    ),
    PdfPageContent(
      pageNumber: 3,
      title: 'Global Market Expansion',
      tag: 'PAGE 3',
      metrics: <String, String>{
        'Active Jurisdictions': '42 Countries',
        'Enterprise Contracts': '1,280+',
        'Net Retention': '134%',
      },
      paragraphs: <String>[
        'Our cross-border enterprise adoption expanded significantly across Europe and '
            'the Asia-Pacific region during the previous quarters.',
        'The mobile scanner pipeline demonstrated strong financial growth through '
            'streamlined team subscriptions and rapid on-device document extraction.',
      ],
    ),
    PdfPageContent(
      pageNumber: 4,
      title: 'Pipeline Engineering',
      tag: 'PAGE 4',
      metrics: <String, String>{
        'Average Processing': '34 ms',
        'Compression Ratio': '72%',
        'Offline Availability': '100%',
      },
      paragraphs: <String>[
        'High-performance rasterization and client-side vector processing enable '
            'instantaneous document manipulation without cloud dependency.',
        'Memory optimization algorithms guarantee sub-second rendering for complex '
            'multi-page portfolios and high-resolution camera captures.',
      ],
    ),
    PdfPageContent(
      pageNumber: 5,
      title: 'Cryptographic Security',
      tag: 'PAGE 5',
      metrics: <String, String>{
        'Cipher Standard': 'AES-256 GCM',
        'Key Management': 'Hardware Enclave',
        'Zero-Trust Matrix': 'Level 4',
      },
      paragraphs: <String>[
        'Document encryption applies military-grade AES-256 ciphers protected by on-device '
            'secure enclaves before files are written to internal flash storage.',
        'Password-protected PDFs ensure sensitive contracts, NDAs, and corporate ledgers '
            'remain unreadable to unauthorized external tools.',
      ],
    ),
    PdfPageContent(
      pageNumber: 6,
      title: 'Forward-Looking Outlook',
      tag: 'PAGE 6',
      metrics: <String, String>{
        'Projected Target': 'Q4 2026',
        'Platform Coverage': 'Android / iOS',
        'User Target': '10M MAU',
      },
      paragraphs: <String>[
        'Looking forward into the upcoming quarters, the company will accelerate edge '
            'AI capabilities, intelligent form detection, and seamless multi-device sync.',
        'Continuous investment in developer toolkits and native UI performance guarantees '
            'best-in-class user satisfaction across global markets.',
      ],
    ),
  ];
}

const List<PdfSource> kDemoPdfSources = <PdfSource>[
  PdfSource(
    id: 'pdf_annual',
    name: 'Annual_Report_2026_Q3.pdf',
    pageCount: 6,
    sizeMb: 2.1,
  ),
  PdfSource(
    id: 'pdf_rent',
    name: 'Rent_Agreement_2026.pdf',
    pageCount: 12,
    sizeMb: 3.4,
  ),
  PdfSource(
    id: 'pdf_tax',
    name: 'Tax_Filing_FY25_Receipt.pdf',
    pageCount: 4,
    sizeMb: 0.9,
  ),
  PdfSource(
    id: 'pdf_passport',
    name: 'Passport_Copy.pdf',
    pageCount: 1,
    sizeMb: 0.4,
  ),
  PdfSource(
    id: 'pdf_bank',
    name: 'Bank_Statement_Oct.pdf',
    pageCount: 8,
    sizeMb: 1.6,
    isEncrypted: true,
  ),
  PdfSource(
    id: 'pdf_proposal',
    name: 'Project_Proposal.pdf',
    pageCount: 24,
    sizeMb: 5.8,
  ),
];

final List<ImageItem> kDemoGalleryImages = List<ImageItem>.generate(18, (
  int index,
) {
  final int num = index + 1;
  final String padded = num.toString().padLeft(3, '0');
  final bool landscape = index % 4 == 2;
  return ImageItem(
    id: 'img_$padded',
    name: 'IMG_$padded.jpg',
    sizeMb: double.parse((0.28 + (index % 5) * 0.11).toStringAsFixed(2)),
    widthPx: landscape ? 1600 : 1200,
    heightPx: landscape ? 1200 : 1600,
  );
});

class DemoPdfToolsRepository implements PdfToolsRepository {
  const DemoPdfToolsRepository();

  @override
  List<PdfSource> getSources() => kDemoPdfSources;

  @override
  List<ImageItem> getMockImages() => kDemoGalleryImages;
}

/// Demo password checker accepting `"demo1234"` for the encrypted sample PDF only.
class DemoPdfPasswordChecker implements PdfPasswordChecker {
  const DemoPdfPasswordChecker();

  @override
  bool matches(String sourceId, String password) =>
      sourceId == 'pdf_bank' && password == 'demo1234';
}

const String kDemoTextToPdfSample =
    'Meeting Summary — Q3 Roadmap\n\n'
    '1. On-device OCR pipeline reached 99.4% accuracy on printed English invoices.\n'
    '2. PDF Tools hub now groups Organise, Optimise, Create, and Convert actions.\n'
    '3. Cloud backup stays strictly scoped to the user Google Drive app folder.';

const ToolResult kDemoSplitPreviewResult = ToolResult(
  title: '3 files created',
  fileNames: <String>[
    'Rent_Agreement_2026_pages_1-3.pdf',
    'Rent_Agreement_2026_pages_4-8.pdf',
    'Rent_Agreement_2026_pages_9-12.pdf',
  ],
  sizeLabel: '3.4 MB',
  pageCount: 12,
);

const ToolResult kDemoCompressPreviewResult = ToolResult(
  title: 'PDF compressed',
  fileNames: <String>['Rent_Agreement_2026_compressed.pdf'],
  sizeLabel: '1.9 MB',
  pageCount: 12,
  extraLine: 'Saved 44% (3.4 MB to 1.9 MB)',
);

const ExportDocumentContext kDemoExportContext = ExportDocumentContext(
  title: 'Rent Agreement 2026',
  pageCount: 12,
);

const ExportOptions kDemoExportOptions = ExportOptions(
  fileName: 'Rent_Agreement_2026',
);

const ExportResult kDemoExportPreviewResult = ExportResult(
  fileName: 'Rent_Agreement_2026.pdf',
  sizeLabel: '3.4 MB',
  pageCount: 12,
  format: ExportFormat.pdf,
  destination: ExportDestination.device,
);
