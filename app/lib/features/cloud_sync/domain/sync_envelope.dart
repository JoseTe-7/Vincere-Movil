import 'dart:convert';

import 'sync_record.dart';

/// Why a sync file cannot be used. Never write over a file that raised one.
enum SyncFormatProblem { corrupt, newerVersion }

class SyncFormatException implements Exception {
  const SyncFormatException(this.problem, [this.detail = '']);

  final SyncFormatProblem problem;
  final String detail;

  @override
  String toString() => 'SyncFormatException(${problem.name}) $detail';
}

/// The versioned JSON envelope of one sync file. Unknown top-level fields, collections and record
/// fields are preserved.
class SyncEnvelope {
  const SyncEnvelope({required this.file, this.collections = const {}, this.extra = const {}});

  static const format = 'vincerehandball.sync';
  static const schemaVersion = 1;
  static const app = 'vincerehandball';

  /// Name without extension, e.g. `profile_and_teams`.
  final String file;
  final Map<String, Map<String, SyncRecord>> collections;
  final Map<String, Object?> extra;

  static const _known = {'format', 'file', 'schemaVersion', 'writtenAt', 'writtenBy', 'collections'};
  static const _recordKnown = {'id', 'updatedAt', 'deletedAt', 'deviceId', 'data'};

  static String baseName(String file) => file.endsWith('.json') ? file.substring(0, file.length - 5) : file;

  static SyncEnvelope decode(String content, String file) {
    Never corrupt(String why) => throw SyncFormatException(SyncFormatProblem.corrupt, '$file: $why');
    final Object? json;
    try {
      json = jsonDecode(content);
    } catch (_) {
      corrupt('not JSON');
    }
    if (json is! Map<String, dynamic> || json['format'] != format) corrupt('not a sync file');
    final version = json['schemaVersion'];
    if (version is! int) corrupt('no schemaVersion');
    if (version > schemaVersion) throw SyncFormatException(SyncFormatProblem.newerVersion, '$file v$version');
    if (json['file'] != baseName(file)) corrupt('holds ${json['file']}');
    final raw = json['collections'];
    if (raw is! Map<String, dynamic>) corrupt('no collections');
    final collections = <String, Map<String, SyncRecord>>{};
    for (final c in raw.entries) {
      final list = c.value;
      if (list is! List) corrupt('${c.key} is not a list');
      final records = <String, SyncRecord>{};
      for (final r in list) {
        if (r is! Map<String, dynamic> || r['id'] is! String || r['updatedAt'] is! int) corrupt('bad record in ${c.key}');
        final deletedAt = r['deletedAt'];
        final data = r['data'] ?? const <String, dynamic>{};
        if (deletedAt is! int? || data is! Map<String, dynamic>) corrupt('bad record in ${c.key}');
        records[r['id'] as String] = SyncRecord(
          id: r['id'] as String,
          deviceId: r['deviceId'] as String? ?? '',
          updatedAt: r['updatedAt'] as int,
          deletedAt: deletedAt,
          data: data,
          extra: {
            for (final e in r.entries)
              if (!_recordKnown.contains(e.key)) e.key: e.value,
          },
        );
      }
      collections[c.key] = records;
    }
    return SyncEnvelope(
      file: baseName(file),
      collections: collections,
      extra: {
        for (final e in json.entries)
          if (!_known.contains(e.key)) e.key: e.value,
      },
    );
  }

  /// The records, without envelope metadata: equal for two files with the same content.
  Map<String, Object?> get content => {
        for (final name in collections.keys.toList()..sort())
          if (collections[name]!.isNotEmpty)
            name: [
              for (final id in collections[name]!.keys.toList()..sort()) _record(collections[name]![id]!),
            ],
      };

  static Map<String, Object?> _record(SyncRecord r) => {
        ...r.extra,
        'id': r.id,
        'updatedAt': r.updatedAt,
        'deletedAt': r.deletedAt,
        'deviceId': r.deviceId,
        'data': r.data,
      };

  /// ASCII only (the rest is `\u` escaped), so no server or client can misread the encoding.
  String encode({required String deviceId, required DateTime writtenAt}) => jsonEncode({
        ...extra,
        'format': format,
        'file': file,
        'schemaVersion': schemaVersion,
        'writtenAt': writtenAt.toUtc().toIso8601String(),
        'writtenBy': {'deviceId': deviceId, 'app': app},
        'collections': content,
      }).replaceAllMapped(
        RegExp(r'[^\x00-\x7F]'),
        (m) => '\\u${m[0]!.codeUnitAt(0).toRadixString(16).padLeft(4, '0')}',
      );
}
