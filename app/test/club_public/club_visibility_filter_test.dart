import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/club_public/club_public_providers.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';
import 'package:vincere_handball/features/club_public/presentation/linked_documents.dart';
import 'package:vincere_handball/features/library/data/library_database.dart';

PublishedClip _clip(String id, PublishScope scope, [String? teamId]) =>
    PublishedClip(id: id, clipId: id, title: id, publishedAt: DateTime(2026), scope: scope, teamId: teamId);

void main() {
  final all = [
    _clip('mine', PublishScope.team, 't1'),
    _clip('other', PublishScope.team, 't2'),
    _clip('unknown-team', PublishScope.team),
    _clip('club', PublishScope.club, 't2'),
    _clip('resource', PublishScope.resource),
  ];

  test('a restricted coach only gets the team items of their teams', () {
    expect([for (final c in visibleToCoach(all, {'t1'})) c.id], ['mine', 'club', 'resource']);
    expect([for (final c in visibleToCoach(all, const {})) c.id], ['club', 'resource']);
  });

  test('an administrator keeps seeing everything', () {
    expect(visibleToCoach(all, null), all);
  });

  test('only the author or an administrator unlinks', () {
    final link = ContentLinkRow(id: 'l', fromId: 'a', toId: 'b', kind: 'video', createdAt: DateTime(2026), authorName: 'Ana Ruiz');
    expect(canUnlink(link, const PublishActor(name: ' ana ruiz ')), isTrue);
    expect(canUnlink(link, const PublishActor(name: 'Marta')), isFalse);
    expect(canUnlink(link, const PublishActor(name: '')), isFalse);
    expect(canUnlink(link, const PublishActor(name: 'Marta', isClubAdmin: true)), isTrue);
  });
}
