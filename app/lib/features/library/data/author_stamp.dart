import '../../club/club_role.dart';

/// Who is writing a clip or a tag: stamped into `authorName/authorRole/authorDeviceId`.
class AuthorStamp {
  const AuthorStamp({required this.name, this.role, this.deviceId});

  final String name;
  final ClubRole? role;
  final String? deviceId;
}
