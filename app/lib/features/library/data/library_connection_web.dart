import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../../core/build_flavor.dart';

/// Drift on wasm, stored by the browser (OPFS or IndexedDB, whatever it offers; no COOP/COEP).
///
/// `web/sqlite3.wasm` must match package:sqlite3 and `web/drift_worker.js` is compiled from
/// `tool/drift_worker.dart`; rebuild both when drift or sqlite3 change.
QueryExecutor openLibraryConnection() {
  if (kIsLanViewer) throw UnsupportedError('The LAN Viewer keeps the current session only (D15)');
  return driftDatabase(
    name: 'library',
    web: DriftWebOptions(sqlite3Wasm: Uri.parse('sqlite3.wasm'), driftWorker: Uri.parse('drift_worker.js')),
  );
}

/// True on the Web App. The LAN bundle ships neither the wasm nor the worker.
const libraryStorageSupported = !kIsLanViewer;
