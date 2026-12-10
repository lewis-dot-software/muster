import 'dart:io';

import 'package:muster/muster.dart';
import 'package:muster/src/load/process_loads.dart';
import 'package:muster/src/model/claim_path.dart';
import 'package:muster/src/store/claims.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/git.dart';
import '../support/hosted.dart';
import '../support/loads.dart';
import '../support/locker.dart';
import '../support/manifests.dart';
import '../support/origin.dart';
import '../support/package_server.dart';
import '../support/packages.dart';
import '../support/spy_runner.dart';
import '../support/write_file.dart';

/// A command the runner was given, beside whether another open found the
/// claim on the test's pub cache held while it ran.
typedef _Ran = ({String command, bool held});

void main() {
  late Directory temp;
  late PackageServer server;
  late SpyRunner runner;
  late Origin origin;
  late Map<String, String> pub;

  /// Each command the runner was given, as it ran.
  late List<_Ran> claimed;

  ClaimPath claim() => .ofPubCache(.of((variables: pub, os: .posix))!);

  setUp(() async {
    temp = await .systemTemp.createTemp('muster-');
    server = await .start();
    pub = pubVariables(temp, server);
    runner = .new({...hermetic(temp), ...pub});
    origin = await .make(temp, runner);
    claimed = [];
    final Claims other = .new(testLocker);
    runner.before = (Command command) async {
      final bool free = await other.holdingIfFree(claim(), () async {});
      claimed.add((command: SpyRunner.givenOf(command), held: !free));
    };
  });

  tearDown(() async {
    await server.close();
    await temp.delete(recursive: true);
  });

  /// Matches [claimed] where each command that runs pub held the claim and
  /// each other command did not, with at least one pub command whose
  /// arguments start with each of [kinds].
  Matcher heldByPubAlone(List<String> kinds) => predicate<List<_Ran>>(
    (List<_Ran> each) =>
        each.every((_Ran ran) => ran.held == ran.command.contains(' pub ')) &&
        kinds.every(
          (String kind) => each.any((_Ran ran) => ran.command.contains(kind)),
        ),
    'every pub command, ${kinds.join(', ')} among them, held the claim, '
    'and no other did',
  );

  test('a lock and a load hold the claim on the pub cache their environment '
      "names while each of a git and a hosted codebase's resolves and its "
      'unpack run, and over no git command', () async {
    final Commit pin = await origin.commit(null, packageFiles('app'));
    await origin.ref('refs/heads/main', pin);
    serveLeaf(server, 'a', '1.0.0', example: true);
    await writeFile(
      atRoot(temp),
      renderManifest([
        entryOf(codebaseOf(origin, pin)),
        hostedEntryOf(hostedOf('a', name: 'lib')),
      ]),
    );
    claimed.clear();
    await loaderIn(temp, runner, variables: pub).lock();
    await loaderIn(temp, runner, variables: pub).load();
    expect(
      claimed,
      heldByPubAlone([
        'dart pub unpack',
        'dart pub get --no-example',
        'dart pub get --enforce-lockfile',
      ]),
    );
  });

  test("a scratch's move holds the claim while its resolve runs, on its "
      "commit's lock and on its checkout's", () async {
    serveLeaf(server, 'leaf', '1.0.0');
    final Commit pin = await origin.commit(null, {
      'pubspec.yaml': hostedPubspec(
        'app',
        '1.0.0',
        dependencies: {'leaf': '^1.0.0'},
      ),
      'pubspec.lock': servedLock('leaf', '1.0.0', server),
    });
    await origin.ref('refs/heads/main', pin);
    await writeFile(
      atRoot(temp),
      renderManifest([entryOf(codebaseOf(origin, pin))]),
    );
    final Muster muster = switch (await loaderIn(
      temp,
      runner,
      variables: pub,
    ).load()) {
      Loaded(:final Muster muster) => muster,
      Refused(:final LoadRefusal reason) => fail('refused: $reason'),
    };
    for (final ScratchLock lock in ScratchLock.values) {
      final Scratch scratch = switch (await muster.scratch(
        .parse('app')!,
        lock: lock,
      )) {
        Scratched(:final Scratch scratch) => scratch,
        final ScratchOutcome other => fail('not scratched: $other'),
      };
      claimed.clear();
      expect(await scratch.move(pin), isA<Moved>());
      expect(claimed, heldByPubAlone(['dart pub get']));
      expect(await scratch.dispose(), isA<Disposed>());
    }
  });

  group('holdingPubCache', () {
    Future<PubCacheHolding<bool>> held(
      Map<String, String> variables, {
      String system = 'linux',
    }) =>
        ProcessLoads(
          environment: () => (variables: variables, os: .posix),
          system: () => system,
        ).holdingPubCache(
          () => Claims(testLocker).holdingIfFree(claim(), () async {}),
        );

    test('runs its act holding the claim on the pub cache the environment '
        'names, and lets it go after', () async {
      expect(
        await held(pub, system: Platform.operatingSystem),
        isA<Held<bool>>().having((Held<bool> h) => h.result, 'free', isFalse),
      );
      expect(
        await Claims(testLocker).holdingIfFree(claim(), () async {}),
        isTrue,
      );
    });

    test('runs its act holding no claim where the environment names no pub '
        'cache', () async {
      expect(
        await held(const {}, system: Platform.operatingSystem),
        isA<Held<bool>>().having((Held<bool> h) => h.result, 'free', isTrue),
      );
    });

    test('runs no act on a system muster takes no claim on', () async {
      expect(
        await held(pub, system: 'freebsd'),
        isA<Unclaimable<bool>>().having(
          (Unclaimable<bool> u) => u.refusal.system,
          'system',
          'freebsd',
        ),
      );
    });

    test("runs no act where the claim's file cannot be made, its failure "
        'on the path the system names', () async {
      final File blocking = .new(p.join(temp.path, 'file'))
        ..writeAsStringSync('');
      bool ran = false;
      expect(
        await ProcessLoads(
          environment: () => (
            variables: {'PUB_CACHE': p.join(blocking.path, 'cache')},
            os: .posix,
          ),
          system: () => Platform.operatingSystem,
        ).holdingPubCache(() async => ran = true),
        isA<HoldFailed<bool>>().having(
          (HoldFailed<bool> f) => f.failure.path,
          'path',
          startsWith(blocking.path),
        ),
      );
      expect(ran, isFalse);
    });
  });
}
