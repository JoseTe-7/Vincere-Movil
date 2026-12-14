import 'package:drift/wasm.dart';

/// Source of web/drift_worker.js. Rebuild from app/ after updating drift:
///   dart compile js -O4 --no-source-maps -o web/drift_worker.js tool/drift_worker.dart
void main() => WasmDatabase.workerMainForOpen();
