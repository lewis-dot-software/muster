import 'dart:io';

import 'package:muster/muster.dart';
import 'package:muster/src/model/clone_path.dart';
import 'package:muster/src/store/runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/app_load.dart';
import '../support/git.dart';
import '../support/host.dart';
import '../support/loads.dart';
import '../support/manifests.dart';
import '../support/reported.dart';
import '../support/scratched_tests.dart';
import '../support/scratches.dart';
import '../support/write_file.dart';

/// The name of the codebase every load here names.
final CodebaseName _app = .parse('app')!;

/// The name no codebase of any load here bears.
final CodebaseName _other = .parse('other')!;

/// Matches a test's failure, its message [message].
Matcher _failsWith(String message) => throwsA(
  isA<TestFailure>().having((TestFailure f) => f.message, 'message', message),
);

void main() {
  late Directory temp;

  setUp(() async {
    temp = await .systemTemp.createTemp('muster-');
  });

  tearDown(() => temp.delete(recursive: true));

  /// A runner in [directory] that starts git with [hermetic]'s environment.
  Runner gitIn(Directory directory) => .new(hermetic(directory), host);

  /// A load in [temp] refused, since it names no manifest and none stands.
  Future<Load> refused() => loaderIn(temp, gitIn(temp)).load();

  /// A load in [temp] of the codebase `app` whose git cannot start.
  Future<Load> unstartable() async {
    await writeManifest(atRoot(temp), [
      codebase('app', '/nowhere', '0' * 40, '.', .dart),
    ]);
    return loaderIn(temp, unstartableIn(temp)).load();
  }

  group('fetchedPackage', () {
    test("gives a fetched codebase's package", () async {
      final Load load = await appLoad(temp, gitIn(temp));
      expect(load.fetchedPackage(_app).path, checkoutAt(temp, 'app'));
    });

    test('fails the test on a refused load, naming its refusal', () async {
      final Load load = await refused();
      expect(load, isA<Refused>());
      expect(
        () => load.fetchedPackage(_app),
        _failsWith('The load refused: ${(load as Refused).reason}'),
      );
    });

    test('fails the test on a name no codebase of the load bears', () async {
      final Load load = await unstartable();
      expect(
        () => load.fetchedPackage(_other),
        _failsWith('other: no codebase of the load bears it'),
      );
    });

    test(
      'fails the test on a codebase not fetched, naming its failure',
      () async {
        final Load load = await unstartable();
        expect(load, loadedWith({'app': isA<Unstartable>()}));
        expect(
          () => load.fetchedPackage(_app),
          _failsWith('app: ${(load as Loaded).outcomes[_app]}'),
        );
      },
    );
  });

  group('scratched', () {
    test('fails the test on a refused load, naming its refusal', () async {
      final Load load = await refused();
      expect(load, isA<Refused>());
      await expectLater(
        load.scratched(_app),
        _failsWith('The load refused: ${(load as Refused).reason}'),
      );
    });

    test('fails the test on a name no codebase of the load bears', () async {
      final Load load = await unstartable();
      await expectLater(
        load.scratched(_other),
        _failsWith('other: no codebase of the load bears it'),
      );
    });

    test('fails the test on a hosted codebase', () async {
      await writeFile(
        atRoot(temp),
        renderManifest([
          hostedEntryOf(hosted('app', 'app', '1.0.0', .alone, .dart)),
        ]),
      );
      final Load load = await loaderIn(temp, unstartableIn(temp)).load();
      await expectLater(
        load.scratched(_app),
        _failsWith('app: a hosted codebase, with no commits to scratch'),
      );
    });

    test('fails the test on a scratch not made, naming its failure', () async {
      final Load load = await unstartable();
      await expectLater(
        load.scratched(_app),
        _failsWith('app: no scratch was made: ${const Unstartable(.git)}'),
      );
      expect(await scratchesLeft(temp), isEmpty);
    });

    test('gives a scratch disposed of as its test ends, and fails a test '
        'whose scratch is not disposed of, naming its failure', () async {
      final ProcessResult run = await Process.run(
        Platform.resolvedExecutable,
        [
          'test',
          '--reporter',
          'json',
          p.join('test', 'support', 'scratched_tests.dart'),
        ],
        workingDirectory: await musterRoot(),
        environment: {scratchedTemp: temp.path},
      );
      expect(run.exitCode, 1, reason: '${run.stdout}${run.stderr}');
      expect(reported(run, .error), [
        'app: the scratch was not disposed of: ${const Unstartable(.git)}',
      ]);
      final Directory disposed = .new(p.join(temp.path, 'disposed'));
      expect(await scratchesLeft(disposed), isEmpty);
      final ClonePath clone = .of(
        cacheDirectoryIn(disposed),
        .parse(p.join(disposed.path, 'origin'))!,
      );
      expect(await worktreesOf(clone, gitIn(disposed)), [
        await resolvedCheckout(disposed, 'app'),
      ]);
    });
  });
}
