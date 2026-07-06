import 'package:flutter/foundation.dart';

/// Debug-only logging. Calls are no-ops in release builds so debug traces
/// never reach production logs/logcat.
class AppLogger {
  static void d(Object? message) {
    if (kDebugMode) {
      debugPrint(message.toString());
    }
  }
}
