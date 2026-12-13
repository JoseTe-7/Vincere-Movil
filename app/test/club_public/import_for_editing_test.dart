import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club_public/data/public_clip_importer.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

/// Only the two calls the importer makes; everything else is unexpected.
class _FakeRepo implements ClubPublishRepository {
  int downloads = 0;
  int marks = 0;

  @override
  Future<PublishedClip> download(String id, {required String destinationPath}) async {
    downloads++;
    await File(destinationPath).writeAsBytes([1, 2, 3, 4]);
    return _clip(id);
  }

  @override
  Future<void> markDownloaded(String id, {required String localClipId, required String localPath}) async => marks++;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

PublishedClip _clip(String id, {String kind = 'video'}) =>
    PublishedClip(id: id, clipId: 'c1', title: 'Gol', publishedAt: DateTime(2026, 1, 1), kind: kind);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late LibraryDatabase db;
  late Directory tmp;
  late _FakeRepo repo;
  late PublicClipImporter importer;
  var n = 0;

  setUp(() async {
    db = LibraryDatabase(NativeDatabase.memory());
    tmp = await Directory.systemTemp.createTemp('imp_edit');
    repo = _FakeRepo();
    n = 0;
    importer = PublicClipImporter(
      db: db,
      repository: repo,
      libraryRoot: () async => tmp.path,
      newId: () => 'id-${n++}',
    );
  });
  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<String> edit(PublishedClip c, {String? sessionId}) => importer.importForEditing(
        c,
        targetSessionId: sessionId,
        sessionName: 'Pública',
        templateName: 't',
        clubId: 'club-1',
      );

  test('creates an independent copy with provenance and computed sha256, without touching the original', () async {
    final id = await edit(_clip('team-a/c1'));
    final row = (await db.clip(id))!;
    expect(row.sourcePublishedId, 'team-a/c1');
    expect(row.importedAt, isNotNull);
    final expected = crypto.sha256.convert([1, 2, 3, 4]).toString();
    expect((row.sourceSha256, row.sha256), (expected, expected));
    expect(await File(row.filePath).exists(), isTrue);
    expect(repo.marks, 0);
  });

  test('keeps the declared sha256 as source and the local file digest apart', () async {
    await db.upsertPublished(PublishedClipRow(
      id: 'team-a/c1',
      clipId: 'c1',
      title: 'Gol',
      tagsJson: '[]',
      publishedAt: DateTime(2026, 1, 1),
      videoFileId: 'v',
      metaFileId: 'm',
      sha256: 'abc',
      downloaded: false,
      kind: 'video',
      scope: 'team',
    ));
    final id = await edit(_clip('team-a/c1'));
    final row = (await db.clip(id))!;
    expect(row.sourceSha256, 'abc');
    expect(row.sha256, crypto.sha256.convert([1, 2, 3, 4]).toString());
    final pub = (await db.publishedById('team-a/c1'))!;
    expect((pub.downloaded, pub.localClipId), (false, null));
  });

  test('files indexed from Drive are grouped by team and collection, not one session per file', () async {
    PublishedClip drive(String file, String? team, String? collection) => PublishedClip(
          id: 'drive:$file',
          clipId: 'drive:$file',
          title: file,
          publishedAt: DateTime(2026, 1, 1),
          teamId: team,
          scope: PublishScope.team,
          collectionId: collection,
        );
    String session(PublishedClip c) => PublicClipImporter.sessionIdFor(c, 'Pública', 'club-1');
    expect(session(drive('a', 't-a', 'c:partidos')), session(drive('b', 't-a', 'c:partidos')));
    expect(session(drive('a', 't-a', null)), session(drive('b', 't-a', null)));
    expect(session(drive('a', 't-a', 'c:partidos')), isNot(session(drive('b', 't-b', 'c:partidos'))));
    expect(session(drive('a', 't-a', 'c:partidos')), isNot(session(drive('b', 't-a', 'c:entrenos'))));

    final a = await edit(drive('a', 't-a', 'c:partidos'));
    final b = await edit(drive('b', 't-a', 'c:partidos'));
    expect((await db.clip(a))!.sessionId, (await db.clip(b))!.sessionId);
  });

  test('is idempotent: a second call returns the same copy without downloading again', () async {
    final a = await edit(_clip('team-a/c1'));
    final b = await edit(_clip('team-a/c1'));
    expect(b, a);
    expect(repo.downloads, 1);
    expect((await db.select(db.clips).get()).length, 1);
  });

  test('imports again if the earlier copy file is gone', () async {
    final a = await edit(_clip('team-a/c1'));
    await File((await db.clip(a))!.filePath).delete();
    final b = await edit(_clip('team-a/c1'));
    expect(b, isNot(a));
  });

  test('rejects anything but videos', () async {
    expect(() => edit(_clip('team-a/d1', kind: 'document')), throwsArgumentError);
    expect(repo.downloads, 0);
  });

  test('files the copy in targetSessionId when it exists', () async {
    await db.into(db.sessions).insert(SessionRow(
          id: 's1',
          name: 'Mia',
          type: SessionType.other,
          startedAt: DateTime(2026, 1, 1),
          templateId: null,
          author: null,
          authorId: null,
          clubId: 'club-1',
          teamId: null,
        ));
    final id = await edit(_clip('team-a/c1'), sessionId: 's1');
    expect((await db.clip(id))!.sessionId, 's1');
  });
}
