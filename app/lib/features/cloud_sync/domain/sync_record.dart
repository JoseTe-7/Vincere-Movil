/// One synced row. Pure Dart. [updatedAt] and [deletedAt] are epoch milliseconds UTC; a non-null
/// [deletedAt] is a tombstone. [data] holds the table columns, never local paths. [extra] keeps the
/// record fields this version does not know, so writing the file back does not lose them.
class SyncRecord {
  const SyncRecord({
    required this.id,
    required this.deviceId,
    required this.updatedAt,
    this.deletedAt,
    this.data = const {},
    this.extra = const {},
  });

  final String id;
  final String deviceId;
  final int updatedAt;
  final int? deletedAt;
  final Map<String, Object?> data;
  final Map<String, Object?> extra;

  bool get isDeleted => deletedAt != null;

  SyncRecord copyWith({
    String? deviceId,
    int? updatedAt,
    int? deletedAt,
    Map<String, Object?>? data,
    Map<String, Object?>? extra,
  }) =>
      SyncRecord(
        id: id,
        deviceId: deviceId ?? this.deviceId,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        data: data ?? this.data,
        extra: extra ?? this.extra,
      );
}
