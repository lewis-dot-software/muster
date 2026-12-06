import 'dart:io';

import 'package:muster/src/model/environment.dart';
import 'package:muster/src/model/os.dart';
import 'package:path/path.dart' as p;

/// The absolute path, normalised, of the file [name] in the first directory
/// on [environment]'s `PATH` that holds one, the `PATH` split on its system's
/// path list separator, each empty entry passed over and each relative one
/// read from the test process's working directory, or null where none holds
/// one.
String? onPath(String name, Environment environment) {
  final Os os = environment.os;
  for (final String directory in (environment.variables['PATH'] ?? '').split(
    os.pathListSeparator,
  )) {
    if (directory.isEmpty) continue;
    // The system's own context, since a styled one reads a relative path
    // from `.` and leaves it relative.
    final String file = p.normalize(p.absolute(os.paths.join(directory, name)));
    if (File(file).existsSync()) return file;
  }
  return null;
}
