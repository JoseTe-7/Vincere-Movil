import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences.dart';
import '../library/library_providers.dart';
import 'google_drive_service.dart';
import '../playlists/dossier.dart';
import 'staff_role.dart';

export 'staff_role.dart';

/// Identity of the coach/analyst using this device. Its [analystId] is generated once and is the
/// stable author key to stamp on tags/sessions, so several taggers can later be merged by id.
class AnalystProfile {
  const AnalystProfile({
    required this.analystId,
    this.fullName = '',
    this.club = '',
    this.role,
  });

  final String analystId;
  final String fullName;
  final String club;
  final StaffRole? role;

  /// Short, human-shareable code, e.g. `VH-7K3Q9A`.
  String get shortCode => 'VH-${analystId.substring(0, 6).toUpperCase()}';

  /// Default author written into session/tag metadata: «Nombre · Rol».
  String get authorLabel {
    final name = fullName.trim();
    if (name.isEmpty) return shortCode;
    return role == null ? name : '$name · ${role!.label}';
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  AnalystProfile copyWith({String? fullName, String? club, StaffRole? role}) =>
      AnalystProfile(analystId: analystId, fullName: fullName ?? this.fullName, club: club ?? this.club, role: role ?? this.role);
}

class AnalystProfileNotifier extends Notifier<AnalystProfile> {
  static const nameKey = 'profile.name';
  static const clubKey = 'profile.club';
  static const roleKey = 'profile.staffRole';
  static const idKey = 'profile.analystId';

  @override
  AnalystProfile build() {
    final prefs = ref.read(sharedPreferencesProvider);
    var id = prefs.getString(idKey);
    if (id == null || id.length < 6) {
      const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
      final rnd = Random.secure();
      id = List.generate(12, (_) => alphabet[rnd.nextInt(alphabet.length)]).join();
      prefs.setString(idKey, id);
    }
    return AnalystProfile(
      analystId: id,
      fullName: prefs.getString(nameKey) ?? '',
      club: prefs.getString(clubKey) ?? '',
      role: StaffRole.parse(prefs.getString(roleKey)),
    );
  }

  Future<void> save({required String fullName, required String club, StaffRole? role}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(nameKey, fullName.trim());
    await prefs.setString(clubKey, club.trim());
    if (role == null) {
      await prefs.remove(roleKey);
    } else {
      await prefs.setString(roleKey, role.name);
    }
    state = AnalystProfile(analystId: state.analystId, fullName: fullName.trim(), club: club.trim(), role: role);
  }
}

final analystProfileProvider = NotifierProvider<AnalystProfileNotifier, AnalystProfile>(AnalystProfileNotifier.new);

/// Default Google Drive destination folder (id null = «Mi unidad»).
class DriveTarget {
  const DriveTarget({this.id, this.name});
  final String? id;
  final String? name;
  String get label => name ?? 'Mi unidad';

  /// The folder to open the picker in; null means «Mi unidad».
  DriveFolder? get folder => id == null ? null : DriveFolder(id: id!, name: name ?? ''); 
}

class DriveTargetNotifier extends Notifier<DriveTarget> {
  static const idKey = 'drive.defaultFolderId';
  static const nameKey = 'drive.defaultFolderName';

  @override
  DriveTarget build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return DriveTarget(id: prefs.getString(idKey), name: prefs.getString(nameKey));
  }

  Future<void> set(String? id, String? name) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (id == null) {
      await prefs.remove(idKey);
      await prefs.remove(nameKey);
    } else {
      await prefs.setString(idKey, id);
      await prefs.setString(nameKey, name ?? '');
    }
    state = DriveTarget(id: id, name: name);
  }
}

final driveTargetProvider = NotifierProvider<DriveTargetNotifier, DriveTarget>(DriveTargetNotifier.new);

class ActivitySummary {
  const ActivitySummary({required this.sessions, required this.clips, required this.playlists});
  final int sessions;
  final int clips;
  final int playlists;
}

/// Real counters read from the local library (SQLite) and the playlists store.
final activitySummaryProvider = FutureProvider.autoDispose<ActivitySummary>((ref) async {
  final playlists = ref.watch(dossiersProvider).length;
  if (!ref.watch(libraryEnabledProvider)) {
    return ActivitySummary(sessions: 0, clips: 0, playlists: playlists);
  }
  // Only what the active coach may see (ClubScope), not the whole club's library.
  final sessions = await ref.watch(librarySessionsProvider.future);
  final clips = sessions.fold<int>(0, (sum, s) => sum + s.clipCount);
  return ActivitySummary(sessions: sessions.length, clips: clips, playlists: playlists);
});
