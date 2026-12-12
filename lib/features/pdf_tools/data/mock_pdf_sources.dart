import '../domain/images_to_pdf_spec.dart';
import '../domain/pdf_source.dart';
import '../domain/pdf_tools_repository.dart';

const List<PdfSource> kMockPdfSources = <PdfSource>[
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

final List<ImageItem> kMockGalleryImages = List<ImageItem>.generate(18, (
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

class MockPdfToolsRepository implements PdfToolsRepository {
  const MockPdfToolsRepository();

  @override
  List<PdfSource> getSources() => kMockPdfSources;

  @override
  List<ImageItem> getMockImages() => kMockGalleryImages;
}
