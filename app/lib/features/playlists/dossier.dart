import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/preferences.dart';

/// One clip of a dossier with the coach's tactical note for it.
@immutable
class DossierItem {
  const DossierItem({required this.clipId, this.note = ''});

  factory DossierItem.fromJson(Map<String, dynamic> j) =>
      DossierItem(clipId: j['clipId'] as String, note: j['note'] as String? ?? '');

  final String clipId;
  final String note;

  DossierItem withNote(String value) => DossierItem(clipId: clipId, note: value);

  Map<String, dynamic> toJson() => {'clipId': clipId, if (note.isNotEmpty) 'note': note};
}

/// An ordered playlist of clips from any session, exported as one video.
@immutable
class Dossier {
  const Dossier({
    required this.id,
    required this.name,
    required this.createdAt,
    this.items = const [],
    this.sectionIntros = true,
  });

  factory Dossier.fromJson(Map<String, dynamic> j) => Dossier(
        id: j['id'] as String,
        name: j['name'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch((j['createdAt'] as num).toInt()),
        items: [for (final i in j['items'] as List<dynamic>) DossierItem.fromJson(i as Map<String, dynamic>)],
        sectionIntros: j['sectionIntros'] as bool? ?? true,
      );

  final String id;
  final String name;
  final DateTime createdAt;
  final List<DossierItem> items;

  /// Adds a section slide (session / rival name) before each run of clips of the same session.
  final bool sectionIntros;

  Dossier copyWith({String? name, List<DossierItem>? items, bool? sectionIntros}) => Dossier(
        id: id,
        name: name ?? this.name,
        createdAt: createdAt,
        items: items ?? this.items,
        sectionIntros: sectionIntros ?? this.sectionIntros,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'items': [for (final i in items) i.toJson()],
        'sectionIntros': sectionIntros,
      };
}

/// Recopilaciones (formerly «dossiers», hence the names in code) live in shared_preferences (the library schema is untouched); they only hold clip ids.
class DossiersNotifier extends Notifier<List<Dossier>> {
  static const storageKey = 'playlists.dossiers.v1';

  @override
  List<Dossier> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(storageKey);
    if (raw == null) return const [];
    try {
      return [for (final j in jsonDecode(raw) as List<dynamic>) Dossier.fromJson(j as Map<String, dynamic>)];
    } catch (_) {
      return const [];
    }
  }

  Dossier create(String name) {
    final d = Dossier(id: const Uuid().v4(), name: name.trim().isEmpty ? 'Recopilación' : name.trim(), createdAt: DateTime.now());
    _set([d, ...state]);
    return d;
  }

  void rename(String id, String name) => _edit(id, (d) => d.copyWith(name: name.trim().isEmpty ? d.name : name.trim()));

  void delete(String id) => _set([
        for (final d in state)
          if (d.id != id) d,
      ]);

  /// Appends clips not already in the dossier, keeping the order given.
  void addClips(String id, Iterable<String> clipIds) => _edit(id, (d) {
        final have = {for (final i in d.items) i.clipId};
        return d.copyWith(items: [
          ...d.items,
          for (final c in clipIds)
            if (have.add(c)) DossierItem(clipId: c),
        ]);
      });

  void removeClip(String id, String clipId) =>
      _edit(id, (d) => d.copyWith(items: [for (final i in d.items) if (i.clipId != clipId) i]));

  void reorder(String id, int oldIndex, int newIndex) => _edit(id, (d) {
        final list = [...d.items];
        final item = list.removeAt(oldIndex);
        list.insert(newIndex.clamp(0, list.length), item);
        return d.copyWith(items: list);
      });

  /// Moves one step up (-1) or down (+1).
  void move(String id, int index, int delta) {
    final d = state.where((d) => d.id == id).firstOrNull;
    if (d == null) return;
    final target = index + delta;
    if (index < 0 || index >= d.items.length || target < 0 || target >= d.items.length) return;
    reorder(id, index, target);
  }

  void setNote(String id, String clipId, String note) => _edit(
        id,
        (d) => d.copyWith(items: [for (final i in d.items) i.clipId == clipId ? i.withNote(note.trim()) : i]),
      );

  void setSectionIntros(String id, bool value) => _edit(id, (d) => d.copyWith(sectionIntros: value));

  void _edit(String id, Dossier Function(Dossier) change) =>
      _set([for (final d in state) d.id == id ? change(d) : d]);

  void _set(List<Dossier> next) {
    state = next;
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setString(storageKey, jsonEncode([for (final d in next) d.toJson()]))
          .catchError((Object e) {
        debugPrint('Could not save dossiers: $e');
        return false;
      }),
    );
  }
}

final dossiersProvider = NotifierProvider<DossiersNotifier, List<Dossier>>(DossiersNotifier.new);
