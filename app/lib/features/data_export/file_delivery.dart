import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'file_delivery_web.dart' if (dart.library.io) 'file_delivery_io.dart' as platform;

/// Hands a generated file to the user: the share sheet on native, a browser download on web.
typedef FileDelivery = Future<void> Function(String fileName, List<int> bytes, String mimeType);

final fileDeliveryProvider = Provider<FileDelivery>((_) => platform.deliverFile);
