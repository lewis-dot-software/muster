import 'package:muster/src/store/process_environment.dart';

import 'host.dart';
import 'on_path.dart';

/// Why a test that starts the Flutter SDK's `flutter` skips, where none
/// stands on the test process's `PATH`, or null where one stands.
String? get flutterSkipped {
  final String name = switch (host) {
    .posix => 'flutter',
    .windows => 'flutter.bat',
  };
  return onPath(name, processEnvironment()) == null
      ? 'needs flutter on PATH, and none stands'
      : null;
}
