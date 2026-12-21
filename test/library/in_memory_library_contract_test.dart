import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/data/in_memory_library_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'library_repository_contract.dart';

void main() {
  defineLibraryRepositoryContractSuite(
    suiteName: 'InMemoryLibraryRepository Contract',
    createRepository: ({DateTime Function()? clock}) async =>
        InMemoryLibraryRepository(clock: clock),
  );

  test('LibraryStoreNotifier FIFO preserves createFolder before moveDocuments in same frame', () async {
    final InMemoryLibraryRepository repo = InMemoryLibraryRepository();
    final doc = await repo.createDocumentFromPageFiles(
      title: 'Doc 1',
      pages: const [],
    );

    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        libraryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(libraryStoreProvider.notifier);
    final created = notifier.createFolder(
      name: 'Urgent',
      categoryColorKey: 'indigo',
      icon: Icons.folder,
    );
    notifier.moveDocuments(<String>{doc.id}, created.id);
    await notifier.idle;

    final state = container.read(libraryStoreProvider);
    expect(state.folders.map((f) => f.id), contains(created.id));
    expect(
      state.documents.firstWhere((d) => d.id == doc.id).folderId,
      created.id,
    );
  });
}
