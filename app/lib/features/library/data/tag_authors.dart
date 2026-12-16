import '../../club/club_role.dart';

/// Who applied one tag of a clip (a row of `ClipTags`). All author fields are null for tags
/// written on this device alone before authorship existed.
class TagAuthorEntry {
  const TagAuthorEntry({required this.tagId, this.name, this.role, this.deviceId});

  final String tagId;
  final String? name;
  final ClubRole? role;
  final String? deviceId;

  /// Same person: by device when both know it, else by name.
  bool sameAuthorAs(TagAuthorEntry other) {
    if (deviceId != null && other.deviceId != null) return deviceId == other.deviceId;
    return (name ?? '').trim().toLowerCase() == (other.name ?? '').trim().toLowerCase();
  }
}

/// Tag author to show next to a tag.
typedef TagAuthorLabel = ({String name, ClubRole? role});

/// Whether [e] was written by this device ([ownDeviceId] / [ownName]). Tags without author are mine.
bool isOwnTagAuthor(TagAuthorEntry e, {String? ownDeviceId, String? ownName}) {
  if (e.name == null && e.deviceId == null) return true;
  if (e.deviceId != null && ownDeviceId != null && ownDeviceId.isNotEmpty) return e.deviceId == ownDeviceId;
  final own = (ownName ?? '').trim().toLowerCase();
  return own.isNotEmpty && (e.name ?? '').trim().toLowerCase() == own;
}

/// The authors worth showing for the tags of ONE clip, by tag id. Empty (no noise) when every
/// tag is mine; otherwise each tag with a known author is listed, so a clip tagged by several
/// people (or by someone else) tells who put each tag.
Map<String, TagAuthorLabel> visibleTagAuthors(
  Iterable<TagAuthorEntry> entries, {
  String? ownDeviceId,
  String? ownName,
}) {
  final named = [
    for (final e in entries)
      if ((e.name ?? '').trim().isNotEmpty) e,
  ];
  if (named.isEmpty) return const {};
  final anyForeign = named.any((e) => !isOwnTagAuthor(e, ownDeviceId: ownDeviceId, ownName: ownName));
  if (!anyForeign) return const {};
  return {for (final e in named) e.tagId: (name: e.name!.trim(), role: e.role)};
}
