import '../domain/tag.dart';

const List<Tag> kMockTags = <Tag>[
  Tag(id: 'tag_invoice', name: 'Invoice', colorKey: 'orange'),
  Tag(id: 'tag_contract', name: 'Contract', colorKey: 'indigo'),
  Tag(id: 'tag_id', name: 'ID', colorKey: 'rose'),
  Tag(id: 'tag_tax', name: 'Tax', colorKey: 'emerald'),
  Tag(id: 'tag_personal', name: 'Personal', colorKey: 'violet'),
  Tag(id: 'tag_work', name: 'Work', colorKey: 'sky'),
];

/// Seeded doc->tag assignments yielding: Invoice 3, Contract 2, ID 3, Tax 2, Personal 4, Work 5.
const Map<String, Set<String>> kMockDocTagIds = <String, Set<String>>{
  'doc_1': <String>{'tag_invoice', 'tag_work'},
  'doc_2': <String>{'tag_contract', 'tag_work'},
  'doc_3': <String>{'tag_invoice'},
  'doc_4': <String>{'tag_personal'},
  'doc_5': <String>{'tag_tax'},
  'doc_6': <String>{'tag_personal'},
  'doc_7': <String>{'tag_id', 'tag_personal'},
  'doc_cf_1': <String>{'tag_contract', 'tag_work'},
  'doc_cf_2': <String>{'tag_invoice', 'tag_work'},
  'doc_cf_3': <String>{'tag_work'},
  'doc_cf_4': <String>{'tag_tax'},
  'doc_pi_1': <String>{'tag_id'},
  'doc_pi_2': <String>{'tag_id'},
  'doc_pi_3': <String>{'tag_personal'},
};

class MockTagsRepository implements TagsRepository {
  const MockTagsRepository();

  @override
  List<Tag> loadInitialTags() => kMockTags;

  @override
  Map<String, Set<String>> loadInitialDocTags() => kMockDocTagIds;
}
