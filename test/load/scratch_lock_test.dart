import 'dart:io';

import 'package:muster/muster.dart';
import 'package:muster/src/store/runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/git.dart';
import '../support/hosted.dart';
import '../support/loads.dart';
import '../support/origin.dart';
import '../support/package_server.dart';
import '../support/packages.dart';
import '../support/scratches.dart';
import '../support/spy_runner.dart';

void main() {
  late Directory temp;
  late Origin origin;
  late PackageServer server;
  late SpyRunner pub;

  setUp(() async {
    temp = await .systemTemp.createTemp('muster-');
    origin = await .make(temp, SpyRunner(hermetic(temp)));
    server = await .start();
    for (final String version in ['1.0.0', '1.1.0']) {
      serveLeaf(server, 'leaf', version);
    }
    pub = .new({...hermetic(temp), ...pubVariables(temp, server)});
  });

  tearDown(() async {
    await server.close();
    await temp.delete(recursive: true);
  });

  Future<Muster> loaded(
    List<GitCodebase> codebases, {
    required Runner by,
  }) async {
    await writeManifest(atRoot(temp), codebases);
    final Load load = await loaderIn(temp, by).load();
    return switch (load) {
      Loaded(:final Muster muster) => muster,
      Refused(:final LoadRefusal reason) => fail('refused: $reason'),
    };
  }

  /// A commit of the package `app` depending on `leaf` by [constraint],
  /// its own lock pinning `leaf` at [locked], after [parent].
  Future<Commit> leafCommit(
    Commit? parent,
    String locked, {
    String constraint = '^1.0.0',
  }) => origin.commit(parent, {
    'pubspec.yaml': hostedPubspec(
      'app',
      '1.0.0',
      dependencies: {'leaf': constraint},
    ),
    'pubspec.lock': servedLock('leaf', locked, server),
  });

  test('a scratch made on its checkout\'s lock is handed out resolved at its pin, holding the lock its '
      'checkout holds', () async {
    final Commit pin = await leafCommit(null, '1.0.0');
    await origin.ref('refs/heads/main', pin);
    final Muster muster = await loaded([codebaseOf(origin, pin)], by: pub);
    final Scratch scratch = switch (await muster.scratch(
      .parse('app')!,
      lock: .checkout,
    )) {
      Scratched(:final Scratch scratch) => scratch,
      final ScratchOutcome made &&
          (NotNamed() || NotGit() || ScratchFailed()) =>
        fail('$made'),
    };
    expect(await resolvedAt(scratch.package.path), isTrue);
    expect(
      await File(scratch.package.lock.path).readAsBytes(),
      await File(p.join(checkoutAt(temp, 'app'), 'pubspec.lock')).readAsBytes(),
    );
    expect(await scratch.dispose(), isA<Disposed>());
  });

  for (final ScratchLock lock in ScratchLock.values) {
    // The pin's lock pins `leaf` at 1.0.0 and the older commit's own at
    // 1.1.0, so the version a move resolves says which seeded it.
    final (String version, String how) = switch (lock) {
      .afresh => ('1.1.0', "seeded by the commit's own lock"),
      .checkout => ('1.0.0', "seeded by its checkout's lock"),
    };
    test('a move of a scratch made `${lock.name}` resolves `leaf` to '
        '$version, $how, by one resolve', () async {
      final Commit older = await leafCommit(null, '1.1.0');
      final Commit pin = await leafCommit(older, '1.0.0');
      await origin.ref('refs/heads/main', pin);
      final Muster muster = await loaded([codebaseOf(origin, pin)], by: pub);
      final Scratch scratch = switch (await muster.scratch(
        .parse('app')!,
        lock: lock,
      )) {
        Scratched(:final Scratch scratch) => scratch,
        final ScratchOutcome made &&
            (NotNamed() || NotGit() || ScratchFailed()) =>
          fail('$made'),
      };
      pub.commands.clear();
      expect(await scratch.move(older), isA<Moved>());
      expect(await leafIn(scratch.package), version);
      expect(
        pub.given.where((String c) => c.contains('pub get')),
        hasLength(1),
      );
      expect(await scratch.dispose(), isA<Disposed>());
    });
  }

  test("a scratch of a codebase whose lock is `kept` resolves on its kept "
      "lock, at its pin and after a move, its commit's own set aside, "
      'whatever pub serves since', () async {
    final Commit pin = await leafCommit(null, '1.0.0');
    await origin.ref('refs/heads/main', pin);
    await writeManifest(atRoot(temp), [codebaseOf(origin, pin, lock: .kept)]);
    await loaderIn(temp, pub).lock();
    serveLeaf(server, 'leaf', '1.2.0');
    final Muster muster = await loaded([
      codebaseOf(origin, pin, lock: .kept),
    ], by: pub);
    final Scratch scratch = switch (await muster.scratch(
      .parse('app')!,
      lock: .checkout,
    )) {
      Scratched(:final Scratch scratch) => scratch,
      final ScratchOutcome made &&
          (NotNamed() || NotGit() || ScratchFailed()) =>
        fail('$made'),
    };
    expect(await leafIn(scratch.package), '1.1.0');
    expect(await scratch.move(pin), isA<Moved>());
    expect(await leafIn(scratch.package), '1.1.0');
    expect(await scratch.dispose(), isA<Disposed>());
  });

  test('a scratch of a codebase whose kept lock is not there fails as '
      'Unlocked, naming that lock, leaving no directory', () async {
    final Commit pin = await leafCommit(null, '1.0.0');
    await origin.ref('refs/heads/main', pin);
    final Muster muster = await loaded([
      codebaseOf(origin, pin, lock: .kept),
    ], by: pub);
    expect(
      await muster.scratch(.parse('app')!, lock: .checkout),
      isA<ScratchFailed>().having(
        (ScratchFailed s) => s.failure,
        'failure',
        isA<Unlocked>().having(
          (Unlocked u) => p.dirname(u.lock.path),
          'lock\'s directory',
          locksBeside(atRoot(temp)).path,
        ),
      ),
    );
    expect(await scratchesLeft(temp), isEmpty);
    // The load failed as Unlocked too, so the clone keeps no worktree.
    expect(
      await worktreesOf(cloneOf(temp, codebaseOf(origin, pin)), pub),
      isEmpty,
    );
  });

  test('a scratch whose package does not resolve on its lock at its pin '
      "fails as its toolchain's CommandFailed, leaving no directory", () async {
    final Commit pin = await leafCommit(null, '9.0.0', constraint: 'any');
    await origin.ref('refs/heads/main', pin);
    final Muster muster = await loaded([codebaseOf(origin, pin)], by: pub);
    expect(
      await muster.scratch(.parse('app')!, lock: .checkout),
      isA<ScratchFailed>().having(
        (ScratchFailed s) => s.failure,
        'failure',
        isA<CommandFailed>().having(
          (CommandFailed c) => c.command.executable,
          'executable',
          Executable.dart,
        ),
      ),
    );
    expect(await scratchesLeft(temp), isEmpty);
  });
}
