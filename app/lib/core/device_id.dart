import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Preference key of the id of this install (the name predates its use outside the sync).
const deviceIdKey = 'cloudSync.deviceId';

/// Stable id of this install, created on first use.
String installDeviceId(SharedPreferences prefs) {
  var id = prefs.getString(deviceIdKey);
  if (id == null) {
    id = const Uuid().v4();
    prefs.setString(deviceIdKey, id);
  }
  return id;
}
