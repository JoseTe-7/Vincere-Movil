import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/cloud_sync/data/drive_sync_remote.dart';
import 'package:vincere_handball/features/cloud_sync/domain/sync_envelope.dart';
import 'package:vincere_handball/features/cloud_sync/domain/sync_record.dart';
import 'package:vincere_handball/features/profile/google_drive_service.dart';

class _Node {
  _Node(this.name, this.parent, this.created, {this.content, this.folder = false});

  final String name;
  final String parent;
  final DateTime created;
  String? content;
  final bool folder;
  int revision = 1;
  bool trashed = false;
}

class _FakeDrive implements GoogleDriveService {
  final nodes = <String, _Node>{};
  var _next = 0;

  String add(String name, String parent, {String? content, bool folder = false}) {
    final id = 'id${++_next}';
    nodes[id] = _Node(name, parent, DateTime.utc(2026, 1, _next), content: content, folder: folder);
    return id;
  }

  @override
  Future<({List<DriveFile> files, bool truncated})> listChildren(String folderId, {int maxPages = 10}) async => (
        files: [
          for (final e in nodes.entries)
            if (e.value.parent == folderId && !e.value.trashed)
              DriveFile(
                id: e.key,
                name: e.value.name,
                mimeType: e.value.folder ? DriveSyncRemote.folderMime : 'application/json',
              ),
        ],
        truncated: false,
      );

  @override
  Future<DriveFolder> createFolder(String name, {String? parentId}) async =>
      DriveFolder(id: add(name, parentId ?? 'root', folder: true), name: name);

  @override
  Future<({String id, String? headRevisionId, DateTime? createdTime, DateTime? modifiedTime})> fileMeta(String id) async =>
      (id: id, headRevisionId: 'r${nodes[id]!.revision}', createdTime: nodes[id]!.created, modifiedTime: null);

  @override
  Future<String> downloadText(String fileId) async => nodes[fileId]!.content!;

  @override
  int? get clockOffsetMs => null;

  @override
  Future<String> writeText({
    String? fileId,
    required String name,
    required String parentId,
    required String content,
    void Function(String? headRevisionId, DateTime? modifiedTime)? onWritten,
  }) async {
    final id = fileId ?? add(name, parentId, content: content);
    if (fileId != null) {
      nodes[id]!
        ..content = content
        ..revision += 1;
    }
    onWritten?.call('r${nodes[id]!.revision}', null);
    return id;
  }

  @override
  Future<void> trashFile(String fileId) async => nodes[fileId]!.trashed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('$invocation');
}

String _envelope(String id) => SyncEnvelope(file: 'tag_templates', collections: {
      'templates': {id: SyncRecord(id: id, deviceId: 'd', updatedAt: 1)},
    }).encode(deviceId: 'd', writtenAt: DateTime.utc(2026));

void main() {
  const file = 'tag_templates.json';
  late _FakeDrive drive;
  late DriveSyncRemote remote;

  setUp(() {
    drive = _FakeDrive();
    remote = DriveSyncRemote(drive, deviceId: 'me');
  });

  test('creates the folder and the file once; the revision follows each write', () async {
    expect(await remote.read(file), (content: null, revision: null));
    expect(await remote.revision(file), isNull);
    await remote.write(file, _envelope('a'));
    final first = await remote.revision(file);
    await remote.write(file, _envelope('b'));
    expect(await remote.revision(file), isNot(first));
    expect(drive.nodes.values.where((n) => n.folder).length, 1);
    expect(drive.nodes.values.where((n) => !n.folder).length, 1);
  });

  test('duplicates from a race: the oldest keeps everything, the rest go to the trash', () async {
    final folder = drive.add(DriveSyncRemote.folderName, 'root', folder: true);
    final oldest = drive.add(file, folder, content: _envelope('a'));
    final newer = drive.add(file, folder, content: _envelope('b'));
    final read = await remote.read(file);
    expect(SyncEnvelope.decode(read.content!, file).collections['templates']!.keys, unorderedEquals(['a', 'b']));
    expect((drive.nodes[oldest]!.trashed, drive.nodes[newer]!.trashed), (false, true));
    expect(read.revision, 'r2');
  });

  test('an unreadable duplicate stops everything: nothing is rewritten nor trashed', () async {
    final folder = drive.add(DriveSyncRemote.folderName, 'root', folder: true);
    final good = drive.add(file, folder, content: _envelope('a'));
    final bad = drive.add(file, folder, content: '{broken');
    await expectLater(remote.read(file), throwsA(isA<SyncFormatException>()));
    expect((drive.nodes[good]!.content, drive.nodes[bad]!.trashed), (_envelope('a'), false));
  });
}
