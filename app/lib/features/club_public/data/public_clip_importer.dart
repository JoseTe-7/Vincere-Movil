import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' show sha1, sha256;
import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../library/data/library_database.dart';
import '../../library/data/templates.dart';
import '../domain/club_publish_repository.dart';

/// Copies a published clip into this device's own library: downloads it, files it in a session of
/// the public library and keeps its authorship (the author stays who published it).
class PublicClipImporter {
  PublicClipImporter({
    required LibraryDatabase db,
    required ClubPublishRepository repository,
    required Future<String> Function() libraryRoot,
    String Function()? newId,
  })  : _db = db,
        _repo = repository,
        _root = libraryRoot,
        _newId = newId ?? const Uuid().v4;

  /// `Sport` value that marks the template holding the tags of imported clips.
  static const templateSport = 'club-public';

  final LibraryDatabase _db;
  final ClubPublishRepository _repo;
  final Future<String> Function() _root;
  final String Function() _newId;

  /// The local clip id of [clip], downloading it first unless a copy is already in the library.
  /// [sessionName] / [templateName] name what is created (localized by the caller); the clip is
  /// filed under [clubId] and [teamId] so the private-library visibility rules apply to it.
  Future<String> import(
    PublishedClip clip, {
    required String sessionName,
    required String templateName,
    String? clubId,
    String? teamId,
    File? verifiedCopy,
  }) {
    // Re-entrancy guard: a double tap joins the import in flight instead of copying the clip twice.
    return _inFlight[clip.id] ??= _import(
      clip,
      sessionName: sessionName,
      templateName: templateName,
      clubId: clubId,
      teamId: teamId,
      verifiedCopy: verifiedCopy,
    ).whenComplete(() {
      _inFlight.remove(clip.id);
    });
  }

  final _inFlight = <String, Future<String>>{};

  /// Imports an independent, editable copy of a published video: new clip id, new file, provenance
  /// ([ClipRow.sourcePublishedId], [ClipRow.sourceSha256], [ClipRow.importedAt]). The published
  /// original and its cache row are never touched and nothing is written to Drive. Idempotent: a
  /// second call for the same publication returns the copy already made (if its file still exists).
  /// Only videos can be edited ([ArgumentError] otherwise).
  Future<String> importForEditing(
    PublishedClip clip, {
    String? targetSessionId,
    required String sessionName,
    required String templateName,
    String? clubId,
    String? teamId,
  }) {
    if (clip.kind != 'video') throw ArgumentError.value(clip.kind, 'clip.kind', 'only videos can be imported for editing');
    return _inFlight['edit:${clip.id}'] ??= _import(
      clip,
      sessionName: sessionName,
      templateName: templateName,
      clubId: clubId,
      teamId: teamId,
      forEditing: true,
      targetSessionId: targetSessionId,
    ).whenComplete(() {
      _inFlight.remove('edit:${clip.id}');
    });
  }

  static Future<String> _sha256Of(File f) async => (await sha256.bind(f.openRead()).first).toString();

  Future<String> _import(
    PublishedClip clip, {
    required String sessionName,
    required String templateName,
    String? clubId,
    String? teamId,
    File? verifiedCopy,
    bool forEditing = false,
    String? targetSessionId,
  }) async {
    final recorded = await _db.publishedById(clip.id);
    if (forEditing) {
      final copies = await (_db.select(_db.clips)..where((c) => c.sourcePublishedId.equals(clip.id))).get();
      for (final c in copies) {
        if (await File(c.filePath).exists()) return c.id;
      }
    } else {
      final existing = clip.localClipId == null ? null : await _db.clip(clip.localClipId!);
      if (existing != null && await File(existing.filePath).exists()) return existing.id;
      // Idempotence: the cache may not have recorded a copy yet (e.g. an earlier run was cut short).
      final recordedId = recorded?.localClipId;
      if (recordedId != null && recordedId != clip.localClipId) {
        final again = await _db.clip(recordedId);
        if (again != null && await File(again.filePath).exists()) return again.id;
      }
    }

    final target0 = targetSessionId == null ? null : await (_db.select(_db.sessions)..where((s) => s.id.equals(targetSessionId))).getSingleOrNull();
    final session = target0 ?? await _sessionFor(clip, sessionName, clubId: clubId, teamId: teamId);
    final root = await _root();
    final clipId = _newId();
    final dir = Directory(p.join(root, 'clips', session.id));
    await dir.create(recursive: true);
    final target = File(p.join(dir.path, '$clipId.mp4'));
    try {
      // [verifiedCopy]: a download already checked against its checksum (the one used to play it).
      if (verifiedCopy != null && await verifiedCopy.exists()) {
        await verifiedCopy.copy(target.path);
      } else {
        await _repo.download(clip.id, destinationPath: target.path);
      }
      final size = await target.length();
      // [ClipRow.sha256] is always the digest of the local file; what the publication declared
      // goes apart, in [ClipRow.sourceSha256].
      String? localSha;
      String? sourceSha;
      if (forEditing) {
        localSha = await _sha256Of(target);
        final declared = recorded?.sha256;
        sourceSha = declared == null || declared.isEmpty ? localSha : declared;
      }
      final templateId = await _templateWithTags(templateName, [for (final t in clip.tags) t]);
      if (session.templateId == null) await _db.updateSessionTemplate(session.id, templateId);
      final now = DateTime.now();
      await _db.addClip(ClipsCompanion.insert(
        id: clipId,
        sessionId: session.id,
        requestedAt: clip.publishedAt,
        durationMs: Value(clip.durationMs),
        filePath: target.path,
        sizeBytes: size,
        title: Value(clip.title),
        notes: Value(clip.notes),
        trimStartMs: Value(clip.trimStartMs),
        trimEndMs: Value(clip.trimEndMs),
        authorName: Value(clip.authorName),
        authorRole: Value(clip.authorRole),
        authorDeviceId: Value(clip.authorDeviceId),
        sha256: Value(localSha),
        sourcePublishedId: Value(forEditing ? clip.id : null),
        sourceSha256: Value(sourceSha),
        importedAt: Value(forEditing ? now : null),
        createdAt: now,
        updatedAt: now,
      ));
      final tagIds = await _tagIds(templateId, clip.tags);
      for (final (i, t) in clip.tags.indexed) {
        final id = tagIds[i];
        if (id == null) continue;
        await _db.into(_db.clipTags).insert(
              ClipTagsCompanion.insert(
                clipId: clipId,
                tagId: id,
                authorName: Value(t.authorName),
                authorRole: Value(t.authorRole),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      if (!forEditing) await _repo.markDownloaded(clip.id, localClipId: clipId, localPath: target.path);
      return clipId;
    } catch (_) {
      try {
        if (await target.exists()) await target.delete();
        await _db.deleteClips([clipId]);
      } catch (_) {}
      rethrow;
    }
  }

  /// Stable id of the session that holds what was imported from the same shared folder and name:
  /// derived from the remote team folder (or, for files indexed straight from the folder tree, from
  /// their team and collection), never from a name alone, so a session of the user's own with the
  /// same name is never picked up.
  static String sessionIdFor(PublishedClip clip, String sessionName, String? clubId) {
    final String folder;
    if (clip.id.startsWith('drive:')) {
      // The id is just the file: grouping by it would make one session per clip. The team goes in
      // too, because every team has its own "Partidos".
      final collection = clip.collectionId ?? clip.collectionName?.trim().toLowerCase() ?? '';
      folder = 'drive|${clip.scope.name}|${clip.teamId ?? clip.teamName ?? ''}|$collection';
    } else {
      folder = clip.id.contains('/') ? clip.id.substring(0, clip.id.indexOf('/')) : clip.id;
    }
    final key = '${clubId ?? ''}|$folder|${sessionName.trim().toLowerCase()}';
    return 'pub-${sha1.convert(utf8.encode(key))}';
  }

  Future<SessionRow> _sessionFor(PublishedClip clip, String name, {String? clubId, String? teamId}) async {
    final id = sessionIdFor(clip, name, clubId);
    final existing = await (_db.select(_db.sessions)..where((s) => s.id.equals(id))).getSingleOrNull();
    if (existing != null) return existing;
    final row = SessionRow(
      id: id,
      name: name,
      type: SessionType.other,
      startedAt: DateTime.now(),
      templateId: null,
      author: null,
      authorId: null,
      clubId: clubId,
      teamId: teamId == null || teamId.isEmpty ? null : teamId,
    );
    await _db.into(_db.sessions).insert(row, mode: InsertMode.insertOrIgnore);
    return row;
  }

  Future<String> _templateWithTags(String templateName, List<PublishedTag> tags) async {
    final templates = await _db.templates();
    var id = templates.where((t) => !t.builtIn && t.sport == templateSport).firstOrNull?.id;
    id ??= await _db.createTemplate(name: templateName, sport: templateSport);
    final content = await _db.templateContent(id);
    final have = {for (final t in content?.tags ?? const <TagRow>[]) (t.name ?? '').trim().toLowerCase(): t};
    final wanted = [
      for (final t in content?.tags ?? const <TagRow>[]) LabelSpec(id: t.id, name: t.name, color: t.color),
    ];
    var changed = false;
    for (final t in tags) {
      final key = t.name.trim().toLowerCase();
      if (key.isEmpty || have.containsKey(key)) continue;
      wanted.add(LabelSpec(id: _newId(), name: t.name.trim(), color: t.color));
      have[key] = TagRow(id: wanted.last.id!, templateId: id, name: t.name.trim(), color: t.color, position: 0, archived: false);
      changed = true;
    }
    if (changed) await _db.replaceTags(id, wanted);
    return id;
  }

  /// Tag id of each of [tags] in [templateId], null for the ones the template does not hold.
  Future<List<String?>> _tagIds(String templateId, List<PublishedTag> tags) async {
    final content = await _db.templateContent(templateId);
    final byName = {for (final t in content?.tags ?? const <TagRow>[]) (t.name ?? '').trim().toLowerCase(): t.id};
    return [for (final t in tags) byName[t.name.trim().toLowerCase()]];
  }
}

