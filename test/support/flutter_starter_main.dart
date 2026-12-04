// A program that starts `flutter` through a runner made with its own
// process's `PATH` alone, on the system its one argument names, and writes
// what `flutter` wrote to its standard output.

import 'dart:io';

import 'package:muster/src/store/ran.dart';
import 'package:muster/src/store/runner.dart';

Future<void> main(List<String> arguments) async {
  final Ran ran = await Runner(
    {'PATH': Platform.environment['PATH']!},
    .values.byName(arguments.single),
  ).run((executable: .flutter, arguments: const []));
  stdout.write(ran.stdout);
}
