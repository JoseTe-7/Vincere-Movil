import '../../profile/google_drive_service.dart';
import '../domain/sync_envelope.dart';
import '../domain/sync_merger.dart';
import '../domain/sync_record.dart';
import '../domain/sync_remote.dart';

/// Optional knowledge a remote may offer the engine.
abstract class SyncRemoteDetails {
  /// Server time minus this device's clock, when it could be measured.
  int? get clockOffsetMs;
  String? fileIdOf(String file);
}

/// Sync files in the `VincereHandball_Sync` folder of the user's Drive (`drive.file` is enough: the
/// app only sees what it created). Two devices creating a file at the same time leave duplicates:
/// the oldest one stays, the others are merged into it and go to the trash.
class DriveSyncRemote implements SyncRemote, SyncRemoteDetails {
  DriveSyncRemote(this.drive, {required this.deviceId, DateTime Function()? now}) : now = now ?? DateTime.now;

  static const folderName = 'VincereHandball_Sync';
  static const folderMime = 'application/vnd.google-apps.folder';

  final GoogleDriveService drive;
  final String deviceId;
  final DateTime Function() now;

  final _ids = <String, String>{};
  List<String>? _folders;
  int? _clockOffsetMs;

  /// From the `Date` header of Drive's responses; where the browser hides it, from the
  /// modification time of the last file written.
  @override
  int? get clockOffsetMs => drive.clockOffsetMs ?? _clockOffsetMs;

  @override
  String? fileIdOf(String file) => _ids[file];

  Future<List<String>> _folderIds() async {
    final found = [
      for (final f in (await drive.listChildren('root')).files)
        if (f.name == folderName && f.mimeType == folderMime) f.id,
    ];
    if (found.isEmpty) return const [];
    return _folders = await _oldestFirst(found);
  }

  Future<String> _folderForWriting() async {
    var folders = _folders ?? await _folderIds();
    if (folders.isEmpty) folders = _folders = [(await drive.createFolder(folderName)).id!];
    return folders.first;
  }

  Future<List<String>> _oldestFirst(List<String> ids) async {
    if (ids.length < 2) return ids;
    final dated = [
      for (final id in ids) (id, (await drive.fileMeta(id)).createdTime ?? DateTime.utc(9999)),
    ]..sort((a, b) {
        final c = a.$2.compareTo(b.$2);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final d in dated) d.$1];
  }

  Future<List<String>> _locate(String file) async {
    final found = <String>[
      for (final folder in await _folderIds())
        for (final f in (await drive.listChildren(folder)).files)
          if (f.name == file) f.id,
    ];
    final ordered = await _oldestFirst(found);
    if (ordered.isEmpty) {
      _ids.remove(file);
    } else {
      _ids[file] = ordered.first;
    }
    return ordered;
  }

  Future<String> _revisionOf(String id) async {
    final meta = await drive.fileMeta(id);
    return meta.headRevisionId ?? '${meta.modifiedTime?.toIso8601String()}';
  }

  @override
  Future<({String? content, String? revision})> read(String file) async {
    final ids = await _locate(file);
    if (ids.isEmpty) return (content: null, revision: null);
    if (ids.length > 1) await _mergeDuplicates(file, ids);
    // Revision first: a write landing in between is then noticed before we overwrite it.
    final revision = await _revisionOf(ids.first);
    return (content: await drive.downloadText(ids.first), revision: revision);
  }

  /// Any unreadable copy aborts: nothing is rewritten nor trashed.
  Future<void> _mergeDuplicates(String file, List<String> ids) async {
    final copies = [for (final id in ids) SyncEnvelope.decode(await drive.downloadText(id), file)];
    var merged = <String, Map<String, SyncRecord>>{};
    for (final copy in copies) {
      merged = {
        for (final name in {...merged.keys, ...copy.collections.keys})
          name: SyncMerger.merge(merged[name] ?? const {}, copy.collections[name] ?? const {}),
      };
    }
    final envelope = SyncEnvelope(
      file: SyncEnvelope.baseName(file),
      collections: merged,
      extra: {for (final copy in copies.reversed) ...copy.extra},
    );
    await write(file, envelope.encode(deviceId: deviceId, writtenAt: now()));
    for (final id in ids.skip(1)) {
      await drive.trashFile(id);
    }
  }

  @override
  Future<String?> revision(String file) async {
    var id = _ids[file];
    if (id == null) {
      final found = await _locate(file);
      if (found.isEmpty) return null;
      id = found.first;
    }
    return _revisionOf(id);
  }

  @override
  Future<String?> write(String file, String content) async {
    String? revision;
    DateTime? modified;
    final id = await drive.writeText(
      fileId: _ids[file],
      name: file,
      parentId: await _folderForWriting(),
      content: content,
      onWritten: (headRevisionId, modifiedTime) {
        revision = headRevisionId;
        modified = modifiedTime;
      },
    );
    _ids[file] = id;
    // The server's modification time of what we just wrote is its clock right now.
    if (modified != null) _clockOffsetMs = modified!.millisecondsSinceEpoch - now().millisecondsSinceEpoch;
    return revision;
  }
}
