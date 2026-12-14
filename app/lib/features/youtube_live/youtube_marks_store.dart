import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../library/data/library_database.dart';
import '../library/data/templates.dart';
import '../library/library_providers.dart';
import '../library/labels.dart';
import '../viewer/tags/tags.dart';
import '../../l10n/app_localizations.dart';

/// Where the marks of a video live.
abstract interface class MomentStore {
  Stream<List<LinkedMomentRow>> watch(String videoId);
  Future<void> upsert(LinkedMomentRow moment);
  Future<void> delete(String id);
}

class _LibraryMomentStore implements MomentStore {
  _LibraryMomentStore(this._db);

  final LibraryDatabase _db;

  @override
  Stream<List<LinkedMomentRow>> watch(String videoId) => _db.watchLinkedMoments(videoId);

  @override
  Future<void> upsert(LinkedMomentRow moment) => _db.upsertLinkedMoment(moment);

  @override
  Future<void> delete(String id) => _db.deleteLinkedMoment(id);
}

/// Null while this build has no library to keep marks in.
final momentStoreProvider = Provider<MomentStore?>(
  (ref) => ref.watch(libraryEnabledProvider) ? _LibraryMomentStore(ref.watch(libraryDatabaseProvider)) : null,
);

/// A tag folder of the library, as buttons of the marking pad.
typedef MarkTagSet = ({String id, String name, List<ViewerTag> tags});

/// The library's tag folders that have tags; the generic one first.
final markTagSetsProvider = FutureProvider.autoDispose.family<List<MarkTagSet>, AppLocalizations>((ref, l10n) async {
  if (!ref.watch(libraryEnabledProvider)) return const [];
  final db = ref.watch(libraryDatabaseProvider);
  final templates = await ref.watch(libraryTemplatesProvider.future);
  final sets = <MarkTagSet>[];
  for (final template in templates) {
    final content = await db.templateContent(template.id);
    final tags = [for (final t in content?.tags ?? const <TagRow>[]) tagLabel(t)];
    if (tags.isEmpty) continue;
    final set = (id: template.id, name: templateLabel(l10n, template), tags: tags);
    template.id == BuiltInTemplates.generic ? sets.insert(0, set) : sets.add(set);
  }
  return sets;
});
