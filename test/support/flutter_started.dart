import 'dart:io';

import 'package:muster/src/model/os.dart';
import 'package:test/test.dart';

import 'support_program.dart';

/// What the `flutter` a runner on [os] starts wrote to its standard output,
/// the runner made in a process of its own whose whole environment is a
/// `PATH` of [path], so the name the runner starts is found there whichever
/// process's `PATH` Dart looks a bare name up on. The test fails where the
/// process exits with any code but 0.
Future<String> flutterStarted(Os os, String path) async {
  final ProcessResult result = await Process.run(
    Platform.resolvedExecutable,
    await SupportProgram.starter.started([os.name]),
    environment: {'PATH': path},
    includeParentEnvironment: false,
  );
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return result.stdout as String;
}
