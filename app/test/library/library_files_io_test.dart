import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/features/library/data/library_files_io.dart';

void main() {
  test('deletes a clip and its generated thumbnail together', () async {
    final root = await Directory.systemTemp.createTemp('vincere-library-delete-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final session = Directory('${root.path}/clips/session-1');
    await session.create(recursive: true);
    final video = File('${session.path}/clip-1.mp4');
    final thumbnail = File('${video.path}.thumb.jpg');
    final drawings = File('${video.path}.drawings.json');
    final drawingsTemp = File('${video.path}.drawings.json.tmp');
    final drawingsBackup = File('${video.path}.drawings.json.bak');
    await video.writeAsBytes([1, 2, 3]);
    await thumbnail.writeAsBytes([4, 5, 6]);
    await drawings.writeAsString('{\"version\":1,\"drawings\":[]}');
    await drawingsTemp.writeAsString('partial');
    await drawingsBackup.writeAsString('backup');

    await deleteClipFiles([video.path]);

    expect(await video.exists(), isFalse);
    expect(await thumbnail.exists(), isFalse);
    expect(await drawings.exists(), isFalse);
    expect(await drawingsTemp.exists(), isFalse);
    expect(await drawingsBackup.exists(), isFalse);
    expect(await session.exists(), isFalse);
  });
}
