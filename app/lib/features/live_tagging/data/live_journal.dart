import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../library/data/library_database.dart';

/// Write-ahead copy of the match being tagged, kept in preferences (localStorage on web) so it
/// survives a crash or a reload between the tap and the database.
class LiveJournal {
  LiveJournal(this.project);

  AnalysisProjectRow project;
  final Map<String, LinkedMomentRow> marks = {};
  final Set<String> deletedIds = {};

  /// Marks whose database write completed.
  final Set<String> stored = {};

  /// The project row reached the database at least once.
  bool projectStored = false;

  /// The last change of [project] has not reached the database.
  bool projectPending = true;

  Iterable<LinkedMomentRow> get unconfirmed => marks.values.where((m) => !stored.contains(m.id));

  String encode() => jsonEncode({
        'project': project.toJson(),
        'marks': [for (final m in marks.values) m.toJson()],
        'deletedIds': [...deletedIds],
        'stored': [...stored],
        'projectStored': projectStored,
        'projectPending': projectPending,
      });

  static LiveJournal? decode(String? raw) {
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final journal = LiveJournal(AnalysisProjectRow.fromJson(j['project'] as Map<String, dynamic>))
        ..projectStored = j['projectStored'] == true
        ..projectPending = j['projectPending'] != false;
      for (final m in (j['marks'] as List? ?? const [])) {
        final row = LinkedMomentRow.fromJson(m as Map<String, dynamic>);
        journal.marks[row.id] = row;
      }
      journal.deletedIds.addAll((j['deletedIds'] as List? ?? const []).cast<String>());
      journal.stored.addAll((j['stored'] as List? ?? const []).cast<String>());
      return journal;
    } catch (e) {
      debugPrint('Damaged live journal: $e');
      return null;
    }
  }
}

/// One journal per match, so that a match whose database write failed is never overwritten by the
/// next one.
class LiveJournalStore {
  LiveJournalStore(this._prefs);

  static const key = 'analysis.live.journal.v1';
  static const _seenKey = 'analysis.live.seen.v1';

  static String keyOf(String projectId) => '$key.$projectId';

  final SharedPreferences _prefs;

  Future<void> _reload() async {
    try {
      await _prefs.reload();
    } catch (_) {}
  }

  /// What is on disk now (another tab may have written it).
  Future<LiveJournal?> read(String projectId) async {
    await _reload();
    return LiveJournal.decode(_prefs.getString(keyOf(projectId)));
  }

  Future<List<LiveJournal>> readAll() async {
    await _reload();
    return [
      for (final k in _prefs.getKeys())
        if (k.startsWith('$key.')) ?LiveJournal.decode(_prefs.getString(k)),
    ];
  }

  /// The latest wall clock time seen while match [projectId] ran on this device.
  Future<int?> seen(String projectId) async {
    await _reload();
    return _prefs.getInt('$_seenKey.$projectId');
  }

  Future<void> setSeen(String projectId, int epochMs) async {
    try {
      await _prefs.setInt('$_seenKey.$projectId', epochMs);
    } catch (e) {
      debugPrint('Could not note the time: $e');
    }
  }

  Future<void> clearSeen(String projectId) => _prefs.remove('$_seenKey.$projectId');

  /// False when it could not be written (storage full).
  Future<bool> write(LiveJournal journal) async {
    try {
      return await _prefs.setString(keyOf(journal.project.id), journal.encode());
    } catch (e) {
      debugPrint('Could not write the live journal: $e');
      return false;
    }
  }

  Future<void> clear(String projectId) async {
    await _prefs.remove(keyOf(projectId));
    await clearSeen(projectId);
  }
}
