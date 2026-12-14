import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../import_export/domain/import_rules.dart';
import '../../pdf_tools/domain/pdf_tools_repository.dart';
import '../../tags/application/tags_store.dart';
import '../../tags/domain/tag_rules.dart';
import '../../trash/application/trash_providers.dart';
import '../../trash/domain/trash_item.dart';
import '../domain/home_repository.dart';
import 'home_providers.dart';
import 'library_mutations.dart';
import 'library_state.dart';
import 'library_undo.dart';

export 'library_state.dart';
export 'library_undo.dart';

/// Riverpod 3.x Notifier managing mutable in-memory folders & documents.
class LibraryStoreNotifier extends Notifier<LibraryState> {
  @override
  LibraryState build() {
    final HomeRepository repo = ref.watch(homeRepositoryProvider);
    final Map<String, Set<String>> seededTags = ref
        .watch(tagsRepositoryProvider)
        .loadInitialDocTags();
    final List<ScanDocument> allDocs = <ScanDocument>[
      ...repo.documents(),
      ...repo.folderDocuments(),
    ].map((ScanDocument doc) {
      final Set<String>? tags = seededTags[doc.id];
      return tags == null ? doc : doc.copyWith(tagIds: tags);
    }).toList();
    return LibraryState(
      folders: repo.folders(),
      documents: allDocs,
    );
  }

  ScanFolder createFolder({
    required String name,
    required String categoryColorKey,
    required IconData icon,
  }) {
    final ScanFolder created = ScanFolder(
      id: 'folder_custom_${state.nextId}',
      name: name.trim(),
      itemCount: 0,
      lastModified: ScanDocument.mockToday,
      categoryColorKey: categoryColorKey,
      icon: icon,
    );
    state = state.copyWith(
      folders: <ScanFolder>[...state.folders, created],
      nextId: state.nextId + 1,
    );
    return created;
  }

  void updateFolderStyle(
    String folderId, {
    required String name,
    required String categoryColorKey,
    required IconData icon,
  }) {
    final String trimmed = name.trim();
    state = state.copyWith(
      folders: state.folders
          .map(
            (f) => f.id == folderId
                ? f.copyWith(
                    name: trimmed,
                    categoryColorKey: categoryColorKey,
                    icon: icon,
                  )
                : f,
          )
          .toList(),
    );
  }

  void renameFolder(String folderId, String newName) {
    final String trimmed = newName.trim();
    state = state.copyWith(
      folders: state.folders
          .map((f) => f.id == folderId ? f.copyWith(name: trimmed) : f)
          .toList(),
    );
  }

  void deleteFolder(String folderId) {
    final int folderIndex = state.folders.indexWhere((f) => f.id == folderId);
    if (folderIndex == -1) return;
    final ScanFolder folder = state.folders[folderIndex];
    final List<IndexedDocument> removedDocs = <IndexedDocument>[];
    final List<ScanDocument> remainingDocs = <ScanDocument>[];
    for (int i = 0; i < state.documents.length; i++) {
      final ScanDocument doc = state.documents[i];
      if (doc.folderId == folderId) {
        removedDocs.add((index: i, doc: doc));
      } else {
        remainingDocs.add(doc);
      }
    }
    final TrashItem trashFolder = TrashItem(
      id: 'lib_folder_${folder.id}_${state.nextId}',
      title: folder.name,
      isFolder: true,
      itemCount: removedDocs.length,
      typeBadge: 'FOLDER',
      deletedLabel: 'Deleted just now',
      shortDeletedLabel: 'Just now',
      daysLeft: 30,
      sourceFolder: folder,
      sourceFolderDocuments: removedDocs.map((e) => e.doc).toList(),
    );
    ref.read(trashProvider.notifier).addItems(<TrashItem>[trashFolder]);
    state = state.copyWith(
      folders: List<ScanFolder>.from(state.folders)..removeAt(folderIndex),
      documents: remainingDocs,
      lastUndo: DeleteFolderUndo(
        folderIndex: folderIndex,
        folder: folder,
        removedDocs: removedDocs,
        trashItemIds: <String>{trashFolder.id},
      ),
      nextId: state.nextId + 1,
    );
  }

  void moveDocuments(Set<String> ids, String? targetFolderId) {
    if (ids.isEmpty) return;
    final Map<String, String?> prevMap = <String, String?>{};
    final List<ScanDocument> nextDocs = state.documents.map((doc) {
      if (!ids.contains(doc.id)) return doc;
      prevMap[doc.id] = doc.folderId;
      return doc.copyWith(
        folderId: targetFolderId,
        clearFolderId: targetFolderId == null,
      );
    }).toList();
    state = state.copyWith(
      documents: nextDocs,
      lastUndo: MoveDocumentsUndo(previousFolderByDocId: prevMap),
    );
  }

  void renameDocument(String docId, String newTitle) {
    final String trimmed = newTitle.trim();
    state = state.copyWith(
      documents: state.documents
          .map((d) => d.id == docId ? d.copyWith(title: trimmed) : d)
          .toList(),
    );
  }

  bool toggleFavorite(Set<String> ids) {
    if (ids.isEmpty) return false;
    final List<ScanDocument> targets =
        state.documents.where((d) => ids.contains(d.id)).toList();
    final bool nextVal =
        targets.isNotEmpty && !targets.every((d) => d.isFavorite);
    state = state.copyWith(
      documents: state.documents
          .map((d) => ids.contains(d.id) ? d.copyWith(isFavorite: nextVal) : d)
          .toList(),
    );
    return nextVal;
  }

  void duplicateDocuments(Set<String> ids) {
    if (ids.isEmpty) return;
    int counter = state.nextId;
    final List<ScanDocument> nextDocs = <ScanDocument>[];
    for (final ScanDocument doc in state.documents) {
      nextDocs.add(doc);
      if (ids.contains(doc.id)) {
        nextDocs.add(
          doc.copyWith(
            id: 'doc_copy_$counter',
            title: '${doc.title} (copy)',
            modifiedAt: ScanDocument.mockToday,
          ),
        );
        counter++;
      }
    }
    state = state.copyWith(documents: nextDocs, nextId: counter);
  }

  void deleteDocuments(Set<String> ids) {
    if (ids.isEmpty) return;
    final List<IndexedDocument> removed = <IndexedDocument>[];
    final List<ScanDocument> remaining = <ScanDocument>[];
    for (int i = 0; i < state.documents.length; i++) {
      final ScanDocument doc = state.documents[i];
      if (ids.contains(doc.id)) {
        removed.add((index: i, doc: doc));
      } else {
        remaining.add(doc);
      }
    }
    if (removed.isEmpty) return;
    final List<TrashItem> trashItems = buildTrashItemsForDocs(
      removed,
      folders: state.folders,
      startCounter: state.nextId,
    );
    ref.read(trashProvider.notifier).addItems(trashItems);
    state = state.copyWith(
      documents: remaining,
      lastUndo: DeleteDocumentsUndo(
        removedEntries: removed,
        trashItemIds: trashItems.map((t) => t.id).toSet(),
      ),
      nextId: state.nextId + trashItems.length,
    );
  }

  ScanDocument? mergeDocuments(
    List<String> orderedIds, {
    required String name,
    required bool keepOriginals,
  }) {
    final result = computeMergeState(
      state,
      orderedIds,
      name: name,
      keepOriginals: keepOriginals,
    );
    if (result == null) return null;
    if (result.trashItems.isNotEmpty) {
      ref.read(trashProvider.notifier).addItems(result.trashItems);
    }
    state = result.state;
    return result.merged;
  }

  /// Appends validated [items] to the root library folder with unique titles.
  void addImportedDocuments(List<AcceptedImport> items) {
    if (items.isEmpty) return;
    int seq = state.nextId;
    final List<String> existingRootNames = state.documents
        .where((ScanDocument d) => d.folderId == null)
        .map((ScanDocument d) => d.title)
        .toList();
    final List<ScanDocument> created = <ScanDocument>[];
    for (final AcceptedImport item in items) {
      final String title = uniqueName(item.finalTitle, existingRootNames);
      existingRootNames.add(title);
      created.add(
        ScanDocument(
          id: 'doc_imp_${seq++}',
          title: title,
          modifiedAt: ScanDocument.mockToday,
          pageCount: 1,
          sizeMb: item.sizeMb,
          thumbnailVariant: item.isImage
              ? MockDocumentVariant.receipt
              : MockDocumentVariant.invoice,
        ),
      );
    }
    state = state.copyWith(
      documents: <ScanDocument>[...created, ...state.documents],
      nextId: seq,
    );
  }

  /// Locks or unlocks all documents in [ids], recording single-step Undo.
  void setDocumentLocked(Set<String> ids, bool locked) {
    if (ids.isEmpty) return;
    final Map<String, bool> previous = <String, bool>{};
    final List<ScanDocument> nextDocs = state.documents.map((ScanDocument d) {
      if (!ids.contains(d.id)) return d;
      previous[d.id] = d.isLocked;
      return d.copyWith(isLocked: locked);
    }).toList();
    if (previous.isEmpty) return;
    state = state.copyWith(
      documents: nextDocs,
      lastUndo: LockDocumentsUndo(previousLockedByDocId: previous),
    );
  }

  void undoLastAction() {
    final LibraryUndoAction? action = state.lastUndo;
    if (action == null) return;
    final result = computeUndoState(state, action);
    if (result.trashIdsToRemove.isNotEmpty) {
      ref.read(trashProvider.notifier).removeByIds(result.trashIdsToRemove);
    }
    state = result.state;
  }

  void restoreFromTrash(List<TrashItem> items) {
    final res = applyTrashRestoreToLibrary(
      currentFolders: state.folders,
      currentDocs: state.documents,
      restoredItems: items,
    );
    state = state.copyWith(folders: res.folders, documents: res.documents);
  }

  void revertTrashRestore(List<TrashItem> items) {
    final Set<String> removeDocIds = <String>{
      for (final i in items) ?i.sourceDocument?.id,
      for (final i in items)
        for (final d in i.sourceFolderDocuments ?? const <ScanDocument>[]) d.id,
    };
    final Set<String> removeFolderIds = <String>{
      for (final i in items) ?i.sourceFolder?.id,
    };
    state = state.copyWith(
      folders: state.folders
          .where((f) => !removeFolderIds.contains(f.id))
          .toList(),
      documents: state.documents
          .where((d) => !removeDocIds.contains(d.id))
          .toList(),
    );
  }

  /// Applies tri-state tag choices to [docIds] and records Undo. Returns error or null.
  String? assignTags(Set<String> docIds, Map<String, TriChoice> desired) {
    if (docIds.isEmpty) return null;
    final Map<String, Set<String>> prev = <String, Set<String>>{};
    for (final ScanDocument doc in state.documents) {
      if (docIds.contains(doc.id)) {
        prev[doc.id] = doc.tagIds;
      }
    }
    final TagAssignmentResult result = applyTagSelection(prev, desired);
    if (!result.isValid) return result.error;
    final Map<String, Set<String>> updated = result.updated!;
    state = state.copyWith(
      documents: state.documents
          .map(
            (ScanDocument d) => updated.containsKey(d.id)
                ? d.copyWith(tagIds: updated[d.id])
                : d,
          )
          .toList(),
      lastUndo: AssignTagsUndo(previousTagIdsByDocId: prev),
    );
    return null;
  }

  /// Removes [tagId] from all documents and returns affected document IDs.
  Set<String> removeTagFromAll(String tagId) {
    final Set<String> affected = <String>{};
    final List<ScanDocument> next = state.documents.map((ScanDocument d) {
      if (!d.tagIds.contains(tagId)) return d;
      affected.add(d.id);
      return d.copyWith(
        tagIds: Set<String>.from(d.tagIds)..remove(tagId),
      );
    }).toList();
    if (affected.isNotEmpty) {
      state = state.copyWith(documents: next);
    }
    return affected;
  }

  /// Restores [tagId] onto [docIds] (used when undoing tag deletion).
  void restoreTagOnDocs(String tagId, Set<String> docIds) {
    if (docIds.isEmpty) return;
    state = state.copyWith(
      documents: state.documents.map((ScanDocument d) {
        if (!docIds.contains(d.id)) return d;
        return d.copyWith(tagIds: <String>{...d.tagIds, tagId});
      }).toList(),
    );
  }
}

/// Provider exposing the active in-memory library store.
final NotifierProvider<LibraryStoreNotifier, LibraryState> libraryStoreProvider =
    NotifierProvider<LibraryStoreNotifier, LibraryState>(
      LibraryStoreNotifier.new,
    );
