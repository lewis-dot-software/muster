import 'dart:io';

import 'package:path/path.dart' as p;

/// Why a test that starts the Flutter SDK's `flutter` skips, where none
/// stands on the test process's `PATH`, or null where one stands.
String? get flutterSkipped {
  final String name = Platform.isWindows ? 'flutter.bat' : 'flutter';
  final bool stands = (Platform.environment['PATH'] ?? '')
      .split(Platform.isWindows ? ';' : ':')
      .any(
        (String directory) =>
            directory.isNotEmpty && File(p.join(directory, name)).existsSync(),
      );
  return stands ? null : 'needs flutter on PATH, and none stands';
}
