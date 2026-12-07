import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/features/viewer/clips/clip_intro_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('intro priority is player, then team, then general', () async {
    final root = await Directory.systemTemp.createTemp('vincere-intros-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final general = File('${root.path}/general.mp4')..writeAsStringSync('general');
    final team = File('${root.path}/team.mp4')..writeAsStringSync('team');
    final player = File('${root.path}/player.mp4')..writeAsStringSync('player');

    ClipIntroConfig config(String path) => ClipIntroConfig(mediaPath: path, isVideo: true);

    await ClipIntroRepository.save(ClipIntroRepository.generalKey, config(general.path));
    await ClipIntroRepository.save(ClipIntroRepository.teamKey('team-1'), config(team.path));
    await ClipIntroRepository.save(ClipIntroRepository.playerKey('team-1', 'player-7'), config(player.path));

    expect(
      (await ClipIntroRepository.resolve(teamId: 'team-1', playerId: 'player-7'))?.mediaPath,
      player.path,
    );
    await ClipIntroRepository.remove(ClipIntroRepository.playerKey('team-1', 'player-7'));
    expect((await ClipIntroRepository.resolve(teamId: 'team-1', playerId: 'player-7'))?.mediaPath, team.path);
    await ClipIntroRepository.remove(ClipIntroRepository.teamKey('team-1'));
    expect((await ClipIntroRepository.resolve(teamId: 'team-1', playerId: 'player-7'))?.mediaPath, general.path);
  });
}
