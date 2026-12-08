import 'dart:io';

import 'package:muster/muster.dart';
import 'package:muster/src/store/store_fault.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'app_load.dart';
import 'git.dart';
import 'spy_runner.dart';

/// The variable naming the directory [main]'s tests each make a load in a
/// directory of their own under, by its name.
const String scratchedTemp = 'MUSTER_SCRATCHED_TEMP';

/// A load in a directory of its own, beside the `runner` its processes
/// run by.
typedef _RunLoad = (Load load, SpyRunner runner);

/// Tests a test of `scratched` runs by `dart test` apart from itself, since
/// what they show is how a test ends: `disposed` takes a scratch its tear
/// down disposes of, and `undisposed` one whose disposal cannot start git.
void main() {
  final String temp = Platform.environment[scratchedTemp]!;

  Future<_RunLoad> loadIn(String name) async {
    final Directory directory = await .new(
      p.join(temp, name),
    ).create(recursive: true);
    final SpyRunner runner = .new(hermetic(directory));
    return (await appLoad(directory, runner), runner);
  }

  test('disposed', () async {
    final (Load load, _) = await loadIn('disposed');
    final Scratch scratch = await load.scratched(.parse('app')!);
    expect(await Directory(scratch.package.path).exists(), isTrue);
  });

  test('undisposed', () async {
    final (Load load, SpyRunner runner) = await loadIn('undisposed');
    await load.scratched(.parse('app')!);
    runner.before = (Command command) async {
      if (command.arguments.contains('prune')) {
        throw const StoreFault(Unstartable(.git));
      }
    };
  });
}
