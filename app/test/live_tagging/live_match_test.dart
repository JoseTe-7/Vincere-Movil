import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/core/preferences.dart';
import 'package:vincere_handball/features/analysis/analysis_providers.dart';
import 'package:vincere_handball/features/analysis/presentation/mark_labels.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';
import 'package:vincere_handball/features/library/library_providers.dart';
import 'package:vincere_handball/features/live_tagging/data/live_journal.dart';
import 'package:vincere_handball/features/live_tagging/domain/live_clock.dart';
import 'package:vincere_handball/features/live_tagging/live_match_controller.dart';

const minute = 60000;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late LibraryDatabase db;
  late SharedPreferences prefs;
  late int now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = LibraryDatabase(NativeDatabase.memory());
    now = DateTime(2026, 3, 1, 18).millisecondsSinceEpoch;
  });
  tearDown(() => db.close());

  ProviderContainer container() {
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      libraryDatabaseProvider.overrideWithValue(db),
      libraryEnabledProvider.overrideWithValue(true),
      liveNowProvider.overrideWithValue(() => now),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  LiveMatchNotifier match(ProviderContainer c) => c.read(liveMatchProvider.notifier);
  AnalysisProjectRow project(ProviderContainer c) => c.read(liveMatchProvider).project!;
  int clock(ProviderContainer c) => liveClockMs(project(c), now);
  AnalysisRepository repo() => AnalysisRepository(db);

  Future<String> create(ProviderContainer c) async {
    await match(c).recover();
    final id = (await match(c).create(title: 'Derbi', opponent: 'Rival', halfDurationMs: 30 * minute))!;
    await match(c).open(id);
    return id;
  }

  test('the clock and the marks come from the kickoff, not from elapsed ticks', () async {
    final c = container();
    final id = await create(c);
    expect(await match(c).mark(const MarkDraft()), isNull, reason: 'no marks before the whistle');
    expect(clock(c), 0);

    final kickoff = now;
    expect(await match(c).kickoff(), isTrue);
    now += 90000;
    expect(await match(c).kickoff(), isFalse, reason: 'second whistle');
    expect(project(c).kickoffEpochMs, kickoff);
    expect(clock(c), 90000);

    final first = (await match(c).mark(const MarkDraft(playerIds: ['p1', 'p2'], rating: 'positive')))!;
    expect((first.instantMs, first.period, first.startMs, first.endMs), (90000, 1, 80000, 93000));
    expect(first.taggedAtEpochMs, now);

    now = kickoff + 31 * minute;
    await match(c).endFirstHalf();
    now += 10 * minute;
    expect(clock(c), 31 * minute, reason: 'halftime freezes the clock');
    final halftime = (await match(c).mark(const MarkDraft()))!;
    expect(halftime.period, 1);

    final second = now;
    await match(c).startSecondHalf();
    now += 2 * minute;
    expect(clock(c), 32 * minute);
    final late = (await match(c).mark(const MarkDraft()))!;
    expect(late.period, 2);
    expect(late.instantMs, now - kickoff);
    expect(project(c).secondHalfKickoffEpochMs, second);
    expect(markClockMs(late, project(c)), 32 * minute);

    await match(c).finish();
    now += 60 * minute;
    expect(clock(c), 32 * minute);
    expect((await repo().project(id))!.isMatchActive, isFalse);
    expect(await repo().marks(id), hasLength(3));
  });

  test('a new container after the app was killed keeps the same clock', () async {
    final first = container();
    final id = await create(first);
    final kickoff = now;
    await match(first).kickoff();
    now += 5 * minute;
    await match(first).mark(const MarkDraft());
    first.dispose();

    now += 20 * minute;
    final c = container();
    await match(c).recover();
    expect(project(c).id, id);
    expect(project(c).kickoffEpochMs, kickoff);
    expect(clock(c), 25 * minute);
    expect(await repo().marks(id), hasLength(1));
    expect(c.read(liveMatchProvider).recovered, isFalse);
  });

  test('a journal without rows in the database restores them, once', () async {
    final first = container();
    final id = await create(first);
    await match(first).kickoff();
    now += minute;
    await match(first).mark(const MarkDraft(title: 'Gol'));
    first.dispose();
    // As if the app died between the journal and the database.
    final journal = (await LiveJournalStore(prefs).read(id))!
      ..stored.clear()
      ..projectStored = false
      ..projectPending = true;
    await LiveJournalStore(prefs).write(journal);
    await repo().deleteProject(id);

    final c = container();
    await match(c).recover();
    await match(c).recover();
    expect(c.read(liveMatchProvider).recovered, isTrue);
    expect((await repo().project(id))!.kickoffEpochMs, journal.project.kickoffEpochMs);
    expect((await repo().marks(id)).single.title, 'Gol');
    final again = container();
    await match(again).recover();
    expect(await repo().marks(id), hasLength(1));
  });

  test('a finished journal is dropped at a later start; a deletion is not undone', () async {
    final first = container();
    final id = await create(first);
    await match(first).kickoff();
    final mark = (await match(first).mark(const MarkDraft()))!;
    await match(first).finish();
    expect(prefs.getString(LiveJournalStore.keyOf(id)), isNotNull);
    first.dispose();
    await repo().deleteMark(mark.id);

    final c = container();
    await match(c).recover();
    expect(await repo().marks(id), isEmpty);
    expect(prefs.getString(LiveJournalStore.keyOf(id)), isNull);
  });

  test('undo and deletions made elsewhere never come back', () async {
    final c = container();
    final id = await create(c);
    await match(c).kickoff();
    now += minute;
    final a = (await match(c).mark(const MarkDraft(title: 'a')))!;
    now += minute;
    await match(c).mark(const MarkDraft(title: 'b'));
    expect((await match(c).undo())!.title, 'b');
    await repo().deleteMark(a.id);
    // The controller mirrors the database into the journal.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final journal = jsonDecode(prefs.getString(LiveJournalStore.keyOf(id))!) as Map<String, dynamic>;
    expect(journal['marks'], isEmpty);
    c.dispose();

    final next = container();
    await match(next).recover();
    expect(await repo().marks(id), isEmpty);
  });

  test('only one match at a time; another device is read only', () async {
    final c = container();
    final id = await create(c);
    await match(c).kickoff();
    expect(await match(c).create(title: 'Otro', halfDurationMs: 20 * minute), isNull);

    await repo().upsertProject((await repo().project(id))!.copyWith(ownerDeviceId: const Value('other')));
    await LiveJournalStore(prefs).clear(id);
    final next = container();
    await match(next).open(id);
    expect(match(next).isReadOnly(project(next)), isTrue);
    expect(await match(next).mark(const MarkDraft()), isNull);
    expect(await match(next).finish(), isFalse);
  });

  test('a clock jump is detected and correcting the kickoff keeps match time', () async {
    final watch = ClockWatch();
    expect(watch.sample(1000000, Duration.zero), isNull);
    expect(watch.sample(1000500, const Duration(milliseconds: 500)), isNull);
    expect(watch.sample(1061000, const Duration(milliseconds: 1000)), 60000);
    watch.reset();
    expect(watch.sample(9000000, const Duration(seconds: 2)), isNull);

    final c = container();
    final id = await create(c);
    await match(c).kickoff();
    now += 10 * minute;
    final before = (await match(c).mark(const MarkDraft()))!;
    const jump = 60 * minute;
    now += jump + minute;
    match(c).noteClockJump();
    final after = (await match(c).mark(const MarkDraft()))!;
    await match(c).shiftKickoff(jump);
    expect(clock(c), 11 * minute);
    final marks = {for (final m in await repo().marks(id)) m.id: m};
    expect(marks[before.id]!.instantMs, 10 * minute);
    expect(marks[after.id]!.instantMs, 11 * minute);

    now -= 24 * 60 * minute;
    expect(liveClockNegative(project(c), now), isTrue);
    expect(clock(c), 0);
    expect((await match(c).mark(const MarkDraft()))!.instantMs, 0);
  });

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 100));

  /// The database refuses every mark until [allow].
  Future<void> breakMarks() => db.customStatement(
      "CREATE TRIGGER no_marks BEFORE INSERT ON linked_moments BEGIN SELECT RAISE(ABORT, 'full'); END");
  Future<void> allow() => db.customStatement('DROP TRIGGER no_marks');

  test('marks the database did not take survive starting another match', () async {
    final c = container();
    final first = await create(c);
    await match(c).kickoff();
    await breakMarks();
    now += minute;
    await match(c).mark(const MarkDraft(title: 'solo en el diario'));
    expect(c.read(liveMatchProvider).saveFailed, isTrue);
    await match(c).finish();
    final second = await create(c);
    await match(c).kickoff();
    expect(second, isNot(first));
    expect((await LiveJournalStore(prefs).read(first))!.marks.values.single.title, 'solo en el diario');
    expect(await repo().marks(first), isEmpty);
    c.dispose();

    await allow();
    final next = container();
    await match(next).recover();
    expect((await repo().marks(first)).single.title, 'solo en el diario');
    expect(project(next).id, second);
  });

  test('a clock that went back while away is asked about, not corrected', () async {
    final first = container();
    final id = await create(first);
    final kickoff = now;
    await match(first).kickoff();
    now += 10 * minute;
    await match(first).mark(const MarkDraft());
    first.dispose();

    now -= 8 * minute;
    final c = container();
    await match(c).open(id);
    await match(c).observeClock();
    expect(c.read(liveMatchProvider).clockDelta, -8 * minute);
    expect(project(c).kickoffEpochMs, kickoff);
    await match(c).observeClock();
    expect(c.read(liveMatchProvider).clockDelta, -8 * minute, reason: 'still unanswered');

    await match(c).shiftKickoff(c.read(liveMatchProvider).clockDelta!);
    expect(clock(c), 10 * minute);
    await match(c).observeClock();
    expect(c.read(liveMatchProvider).clockDelta, isNull);
  });

  test('a match that ran too long while away offers the last time seen', () async {
    final first = container();
    final id = await create(first);
    await match(first).kickoff();
    now += 20 * minute;
    await match(first).observeClock();
    first.dispose();

    now += 24 * 60 * minute;
    final c = container();
    await match(c).open(id);
    await match(c).observeClock();
    final delta = c.read(liveMatchProvider).clockDelta!;
    expect(delta, 24 * 60 * minute);
    expect(liveClockMs(project(c), now - delta), 20 * minute);
    await match(c).acknowledgeClock();
    await match(c).observeClock();
    expect(c.read(liveMatchProvider).clockDelta, isNull);
    expect(clock(c), 20 * minute + delta);
  });

  test('taking control of a match from another device lets this one finish it', () async {
    final c = container();
    final id = await create(c);
    await match(c).kickoff();
    now += minute;
    await match(c).mark(const MarkDraft(title: 'a'));
    await repo().upsertProject((await repo().project(id))!.copyWith(ownerDeviceId: const Value('other')));
    await settle();
    c.dispose();

    final next = container();
    await match(next).open(id);
    expect(await match(next).finish(), isFalse);
    expect(await match(next).takeControl(id), isTrue);
    expect(match(next).isReadOnly(project(next)), isFalse);
    expect(project(next).ownerDeviceId, next.read(analysisDeviceIdProvider));
    now += minute;
    expect(await match(next).mark(const MarkDraft(title: 'b')), isNotNull);
    expect(await match(next).finish(), isTrue);
    expect((await repo().project(id))!.isMatchActive, isFalse);
    expect([for (final m in await repo().marks(id)) m.title], ['a', 'b']);
  });

  test('a match active elsewhere does not block a new one, but only one is run here', () async {
    final c = container();
    final id = await create(c);
    await match(c).kickoff();
    await repo().upsertProject((await repo().project(id))!.copyWith(ownerDeviceId: const Value('other')));
    await settle();
    final mine = await match(c).create(title: 'Otro', halfDurationMs: 20 * minute);
    expect(mine, isNotNull);
    await match(c).open(mine!);
    await match(c).kickoff();
    expect(await match(c).takeControl(id), isFalse);
    expect((await repo().project(id))!.ownerDeviceId, 'other');
  });

  test('two tabs writing at once keep every mark', () async {
    final a = container();
    final id = await create(a);
    await match(a).kickoff();
    final b = container();
    await match(b).open(id);
    // Nothing reaches the database, so only the shared journal holds the marks.
    await breakMarks();
    now += minute;
    await Future.wait([
      for (var i = 0; i < 5; i++) ...[
        match(a).mark(MarkDraft(title: 'a$i')),
        match(b).mark(MarkDraft(title: 'b$i')),
      ],
    ]);
    expect((await LiveJournalStore(prefs).read(id))!.marks, hasLength(10));
    a.dispose();
    b.dispose();
    await allow();
    await match(container()).recover();
    expect(await repo().marks(id), hasLength(10));
  });

  test('a mark with a tombstone does not come back, even mid match', () async {
    final first = container();
    final id = await create(first);
    await match(first).kickoff();
    final mark = (await match(first).mark(const MarkDraft()))!;
    first.dispose();
    // Deleted by the sync while the app was closed.
    await repo().deleteMark(mark.id);
    await db.into(db.syncEntries).insert(SyncEntriesCompanion.insert(
        collection: 'linkedMoments',
        syncId: mark.id,
        contentHash: '',
        updatedAt: now + minute,
        deletedAt: Value(now + minute),
        deviceId: 'other'));

    final c = container();
    await match(c).recover();
    expect(project(c).isMatchActive, isTrue);
    expect(await repo().marks(id), isEmpty);
    expect((await LiveJournalStore(prefs).read(id))!.marks, isEmpty);
  });

  test('reopening continues from the kickoff', () async {
    final c = container();
    await create(c);
    final kickoff = now;
    await match(c).kickoff();
    now += minute;
    await match(c).finish();
    now += minute;
    expect(await match(c).reopen(), isTrue);
    expect(project(c).isMatchActive, isTrue);
    expect(clock(c), now - kickoff);
  });
}
