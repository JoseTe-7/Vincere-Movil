import 'package:flutter/foundation.dart';

/// Whether the file behind a clip's [ref] is on this device. A clip synced from another device has
/// an empty ref; a native path means nothing in the browser.
bool clipFileAvailable(String ref, {bool web = kIsWeb}) => ref.isNotEmpty && (!web || ref.startsWith('opfs:'));
