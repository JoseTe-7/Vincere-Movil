import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club/club_role.dart';
import 'package:vincere_handball/features/library/data/author_stamp.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/data/tag_authors.dart';
import 'package:vincere_handball/features/library/presentation/tag_author_line.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

void main() {
  group('visibleTagAuthors', () {
    const me = TagAuthorEntry(tagId: 'a', name: 'Ana', deviceId: 'd1');

    test('only my own tags: nothing to show', () {
      expect(visibleTagAuthors([me, const TagAuthorEntry(tagId: 'b', name: 'Ana', deviceId: 'd1')], ownDeviceId: 'd1', ownName: 'Ana'), isEmpty);
      expect(visibleTagAuthors([const TagAuthorEntry(tagId: 'a')], ownDeviceId: 'd1'), isEmpty);
    });

    test('a tag from someone else shows every named author', () {
      final r = visibleTagAuthors(
        [me, const TagAuthorEntry(tagId: 'b', name: 'Luis', role: ClubRole.headCoach, deviceId: 'd2')],
        ownDeviceId: 'd1',
        ownName: 'Ana',
      );
      expect(r.keys, {'a', 'b'});
      expect(r['b'], (name: 'Luis', role: ClubRole.headCoach));
    });

    test('falls back to the name when there is no device id', () {
      expect(visibleTagAuthors([const TagAuthorEntry(tagId: 'a', name: ' ana ')], ownName: 'Ana'), isEmpty);
      expect(visibleTagAuthors([const TagAuthorEntry(tagId: 'a', name: 'Luis')], ownName: 'Ana'), isNotEmpty);
    });
  });

  test('watchSessionTagAuthors lists who applied each tag, per clip, without meta links', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = LibraryDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final s1 = await db.createSession(name: 'A', type: SessionType.training, startedAt: DateTime(2026));
    final s2 = await db.createSession(name: 'B', type: SessionType.training, startedAt: DateTime(2026));
    for (final id in ['c1', 'c2']) {
      await db.addClip(ClipsCompanion.insert(
        id: id,
        sessionId: id == 'c1' ? s1.id : s2.id,
        requestedAt: DateTime(2026),
        filePath: '/f/$id.mp4',
        sizeBytes: 1,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ));
    }
    await db.setClipTags('c1', ['goal'], author: const AuthorStamp(name: 'Ana', deviceId: 'd1'));
    await db.applyRemoteTagAdd(
      'c1',
      'miss',
      author: const AuthorStamp(name: 'Luis', role: ClubRole.headCoach, deviceId: 'd2'),
      eventId: 'e1',
      hostSeq: 1,
    );
    await db.setClipTags('c2', ['goal'], author: const AuthorStamp(name: 'Zed'));

    final map = await db.watchSessionTagAuthors(s1.id).first;
    expect(map.keys, ['c1']);
    final byTag = {for (final e in map['c1']!) e.tagId: e};
    expect(byTag['goal']!.name, 'Ana');
    expect(byTag['miss']!.name, 'Luis');
    expect(byTag['miss']!.role, ClubRole.headCoach);
    expect(byTag['miss']!.deviceId, 'd2');
  });

  testWidgets('TagAuthorLine shows «tag · author» and nothing when empty', (tester) async {
    Future<void> pump(List<({String tag, TagAuthorLabel author})> entries) => tester.pumpWidget(MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: TagAuthorLine(entries: entries)),
        ));

    await pump([(tag: 'Gol', author: (name: 'Luis', role: ClubRole.headCoach))]);
    expect(find.text('Gol · Luis'), findsOneWidget);
    await pump(const []);
    expect(find.byType(Text), findsNothing);
  });
}
