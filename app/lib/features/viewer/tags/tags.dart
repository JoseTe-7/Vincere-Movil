import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../library/data/clip_meta.dart';
import '../../library/labels.dart';
import '../../library/library_providers.dart';

/// Labels the coach assigns to a clip. Viewer-local: the Camera never sees tags.
@immutable
class ViewerTag {
  const ViewerTag({required this.id, this.name, required this.color});

  factory ViewerTag.fromJson(Map<String, dynamic> j) =>
      ViewerTag(id: j['id'] as String, name: j['name'] as String?, color: j['color'] as int);

  final String id;

  /// What the user typed; null for an untouched default or built-in label, which shows its
  /// localized name.
  final String? name;

  /// ARGB.
  final int color;

  Color get colour => Color(color);

  String label(AppLocalizations l10n) => name ?? builtInLabel(l10n, id) ?? id;

  ViewerTag copyWith({String? name, int? color}) =>
      ViewerTag(id: id, name: name ?? this.name, color: color ?? this.color);

  Map<String, dynamic> toJson() => {'id': id, if (name != null) 'name': name, 'color': color};

  @override
  bool operator ==(Object other) => other is ViewerTag && other.id == id && other.name == name && other.color == color;

  @override
  int get hashCode => Object.hash(id, name, color);
}

/// Colours offered by the tag editor; readable on the dark theme.
const tagPalette = <int>[
  0xFF43A047, // green
  0xFFE53935, // red
  0xFF1E88E5, // blue
  0xFFFFB300, // amber
  0xFF8E24AA, // purple
  0xFF00ACC1, // cyan
  0xFFF4511E, // orange
  0xFFD81B60, // pink
  0xFF9E9E9E, // grey
];

/// The tag set, in display order. On Android with a library session these are the tags of the
/// session's template, kept in the library; otherwise (web) they live in shared_preferences
/// (localStorage on web).
class TagsNotifier extends Notifier<List<ViewerTag>> {
  static const storageKey = 'viewer.tags';
  static const good = 'good';
  static const bad = 'bad';
  static const other = 'other';
  static const defaults = [
    ViewerTag(id: good, color: 0xFF43A047),
    ViewerTag(id: bad, color: 0xFFE53935),
    ViewerTag(id: other, color: 0xFF1E88E5),
  ];

  @override
  List<ViewerTag> build() {
    if (ref.watch(activeSessionProvider) case final session?) return session.tags;
    final raw = ref.watch(sharedPreferencesProvider).getString(storageKey);
    if (raw == null) return defaults;
    try {
      return [for (final j in jsonDecode(raw) as List<dynamic>) ViewerTag.fromJson(j as Map<String, dynamic>)];
    } catch (_) {
      return defaults;
    }
  }

  ViewerTag? byId(String? id) => id == null ? null : state.where((t) => t.id == id).firstOrNull;

  /// Adds a tag at the end and returns it.
  ViewerTag add(String name, int color) {
    final tag = ViewerTag(id: const Uuid().v4(), name: name.trim(), color: color);
    _set([...state, tag]);
    return tag;
  }

  void update(String id, {String? name, int? color}) =>
      _set([for (final t in state) t.id == id ? t.copyWith(name: name?.trim(), color: color) : t]);

  void remove(String id) => _set([
        for (final t in state)
          if (t.id != id) t,
      ]);

  /// Undo of [remove]: clips keep the tag id, so they get their tag back.
  void restore(ViewerTag tag, int index) {
    if (state.any((t) => t.id == tag.id)) return;
    _set([...state]..insert(index.clamp(0, state.length), tag));
  }

  /// Moves the tag at [oldIndex] so it ends up at [newIndex].
  void reorder(int oldIndex, int newIndex) {
    final list = [...state];
    list.insert(newIndex, list.removeAt(oldIndex));
    _set(list);
  }

  void _set(List<ViewerTag> tags) {
    state = tags;
    if (ref.read(activeSessionProvider) != null) {
      ref.read(activeSessionProvider.notifier).setTags(tags);
      return;
    }
    // On web this is localStorage, which can be full or unavailable (private mode): keep working
    // with the in-memory tags rather than failing.
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setString(storageKey, jsonEncode([for (final t in tags) t.toJson()]))
          .catchError((Object e) {
        debugPrint('Could not save tags: $e');
        return false;
      }),
    );
  }
}

final tagsProvider = NotifierProvider<TagsNotifier, List<ViewerTag>>(TagsNotifier.new);

/// The tags a clip can be given when it does not belong to the active session: those of its own
/// session's template (a clip reviewed from the library).
@immutable
class ClipLabelChoices {
  const ClipLabelChoices({this.tags = const []});

  final List<ViewerTag> tags;
}

/// Labels of clips outside the active template, by id: the library fills it before opening a
/// clip of another session, so its tag still shows in the review.
class KnownLabelsNotifier extends Notifier<Map<String, ViewerTag>> {
  @override
  Map<String, ViewerTag> build() => const {};

  void addAll(Map<String, ViewerTag> labels) => state = {...state, ...labels};
}

final knownLabelsProvider = NotifierProvider<KnownLabelsNotifier, Map<String, ViewerTag>>(KnownLabelsNotifier.new);

/// Tag of each clip of this session, keyed by requestId so a clip can be tagged while it is still
/// recording or downloading. Session-only on web, like the clips themselves (D15); on Android a
/// resumed session's earlier clips bring their tags back from the library.
class ClipTagsNotifier extends Notifier<Map<String, List<String>>> {
  @override
  Map<String, List<String>> build() => const {};

  /// Backwards-compatible single-tag setter used by older review actions.
  void set(String requestId, String? tagId) => setMany(requestId, tagId == null ? const [] : [tagId]);

  void setMany(String requestId, Iterable<String> tagIds) {
    final ids = tagIds.toSet().toList(growable: false);
    if (ids.isEmpty) {
      state = {...state}..remove(requestId);
    } else {
      state = {...state, requestId: ids};
    }
  }

  void toggle(String requestId, String tagId) {
    final ids = [...(state[requestId] ?? const <String>[])];
    if (ids.contains(tagId)) {
      ids.remove(tagId);
    } else {
      ids.add(tagId);
    }
    setMany(requestId, ids);
  }

  /// Tags that came from the library (a resumed session), not from a tap: multi-tagger mode must
  /// not announce them as new tagging actions.
  final _seeded = <String, Set<String>>{};

  /// True once for each tag [seed] put in; the multi-tagger bridge uses it to skip them.
  bool consumeSeeded(String requestId, String tagId) => _seeded[requestId]?.remove(tagId) ?? false;

  /// Adds the tags of clips this screen did not tag itself, leaving any tag already set alone.
  void seed(Map<String, List<String>> tags) {
    final add = {
      for (final e in tags.entries)
        if (!state.containsKey(e.key)) e.key: List<String>.unmodifiable(e.value),
    };
    for (final e in add.entries) {
      _seeded[e.key] = {...e.value};
    }
    if (add.isNotEmpty) state = {...state, ...add};
  }
}

final clipTagsProvider = NotifierProvider<ClipTagsNotifier, Map<String, List<String>>>(ClipTagsNotifier.new);

/// Rating and player of each clip of this session, keyed by requestId like [clipTagsProvider].
/// A key that is present is written to the library (even an empty value, which clears the clip's
/// rating and player); a clip with no key is never touched.
class ClipMetaNotifier extends Notifier<Map<String, ClipMeta>> {
  @override
  Map<String, ClipMeta> build() => const {};

  void set(String requestId, ClipMeta meta) => state = {...state, requestId: meta};

  /// Adds the meta of clips this screen did not rate itself, leaving any already set alone.
  void seed(Map<String, ClipMeta> metas) {
    final add = {
      for (final e in metas.entries)
        if (!state.containsKey(e.key)) e.key: e.value,
    };
    if (add.isNotEmpty) state = {...state, ...add};
  }
}

final clipMetaProvider = NotifierProvider<ClipMetaNotifier, Map<String, ClipMeta>>(ClipMetaNotifier.new);

/// All labels of clip [requestId], including archived labels from other library sessions.
final clipLabelsProvider = Provider.family<List<ViewerTag>, String>((ref, requestId) {
  final ids = ref.watch(clipTagsProvider.select((m) => m[requestId] ?? const <String>[]));
  final current = {for (final tag in ref.watch(tagsProvider)) tag.id: tag};
  final known = ref.watch(knownLabelsProvider);
  final archived = ref.watch(libraryEnabledProvider)
      ? ref.watch(libraryLabelsProvider).value ?? const <String, ViewerTag>{}
      : const <String, ViewerTag>{};
  final result = <ViewerTag>[];
  for (final id in ids) {
    final tag = current[id] ?? known[id] ?? archived[id];
    if (tag != null) result.add(tag);
  }
  return result;
});

/// The first tag of a clip, kept for places where a compact single label is useful.
final clipTagProvider = Provider.family<ViewerTag?, String>((ref, requestId) =>
    ref.watch(clipLabelsProvider(requestId)).firstOrNull);

/// The post-save tag bar (UX §3.2): offers the tags for the newest save for [visibleFor], then fades.
/// State is the requestId being offered, or null when the bar is hidden.
class PostSaveTagBarNotifier extends Notifier<String?> {
  static const visibleFor = Duration(seconds: 12);

  Timer? _timer;

  @override
  String? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  /// A new save replaces the bar for the newest clip.
  void show(String requestId) {
    _timer?.cancel();
    state = requestId;
    _timer = Timer(visibleFor, dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    state = null;
  }

  void save(Iterable<String> tagIds) {
    final requestId = state;
    if (requestId == null) return;
    ref.read(clipTagsProvider.notifier).setMany(requestId, tagIds);
    dismiss();
  }
}

final postSaveTagBarProvider = NotifierProvider<PostSaveTagBarNotifier, String?>(PostSaveTagBarNotifier.new);
