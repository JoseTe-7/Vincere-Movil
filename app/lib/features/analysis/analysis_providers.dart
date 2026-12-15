import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/device_id.dart';
import '../../core/preferences.dart';
import '../../l10n/app_localizations.dart';
import '../library/data/library_database.dart';
import '../library/data/templates.dart';
import '../library/labels.dart';
import '../library/library_providers.dart';
import '../viewer/tags/tags.dart';
import 'data/analysis_repository.dart';
import 'domain/analysis_time.dart';
import 'domain/mark_draft.dart';

export 'data/analysis_repository.dart';
export 'data/mark_window.dart';
export 'data/project_periods.dart';
export 'domain/analysis_kind.dart';
export 'domain/analysis_time.dart';
export 'domain/mark_draft.dart';
export 'domain/mark_format.dart';
export 'domain/match_periods.dart';

/// Null while this build has no library to keep projects in.
final analysisRepositoryProvider = Provider<AnalysisRepository?>(
  (ref) => ref.watch(libraryEnabledProvider) ? AnalysisRepository(ref.watch(libraryDatabaseProvider)) : null,
);

/// Id of this install, for `AnalysisProjects.ownerDeviceId`.
final analysisDeviceIdProvider = Provider<String>((ref) => installDeviceId(ref.read(sharedPreferencesProvider)));

final analysisProjectsProvider = StreamProvider.autoDispose<List<AnalysisProjectSummary>>(
  (ref) => ref.watch(analysisRepositoryProvider)?.watchProjects() ?? Stream.value(const []),
);

final analysisProjectProvider = StreamProvider.autoDispose.family<AnalysisProjectRow?, String>(
  (ref, id) => ref.watch(analysisRepositoryProvider)?.watchProject(id) ?? Stream.value(null),
);

final projectMarksProvider = StreamProvider.autoDispose.family<List<LinkedMomentRow>, String>(
  (ref, id) => ref.watch(analysisRepositoryProvider)?.watchMarks(id) ?? Stream.value(const []),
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

/// Device preference: the margins of new marks.
class MarkMarginsNotifier extends Notifier<MarkMargins> {
  static const storageKey = 'analysis.live.margins.v1';

  @override
  MarkMargins build() {
    try {
      final j = jsonDecode(ref.watch(sharedPreferencesProvider).getString(storageKey)!) as Map<String, dynamic>;
      return (preMs: j['preMs'] as int, postMs: j['postMs'] as int);
    } catch (_) {
      return (preMs: kLiveDefaultPreMs, postMs: kLiveDefaultPostMs);
    }
  }

  void set({int? preMs, int? postMs}) {
    state = (preMs: preMs ?? state.preMs, postMs: postMs ?? state.postMs);
    unawaited(ref
        .read(sharedPreferencesProvider)
        .setString(storageKey, jsonEncode({'preMs': state.preMs, 'postMs': state.postMs})));
  }
}

final markMarginsProvider = NotifierProvider<MarkMarginsNotifier, MarkMargins>(MarkMarginsNotifier.new);
