import 'dart:async';
import 'dart:io';

import 'package:muster/muster.dart';
import 'package:muster/src/store/claims.dart';
import 'package:muster/src/store/runner.dart';
import 'package:muster/src/store/store_fault.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/chmod.dart';
import '../support/files_under.dart';
import '../support/flutter_skipped.dart';
import '../support/git.dart';
import '../support/hosted.dart';
import '../support/loads.dart';
import '../support/locker.dart';
import '../support/origin.dart';
import '../support/package_server.dart';
import '../support/packages.dart';
import '../support/scratches.dart';
import '../support/skipped_unless_modes_deny.dart';
import '../support/spy_runner.dart';
import '../support/waiting_into.dart';

/// A history on `main`: the codebase `app` pinned at its last commit, and
/// its `commits`, in order.
typedef _History = (GitCodebase app, List<Commit> commits);

void main() {
  late Directory temp;
  late SpyRunner runner;
  late Origin origin;

  setUp(() async {
    temp = await .systemTemp.createTemp('muster-');
    runner = .new(hermetic(temp));
    origin = await .make(temp, runner);
  });

  tearDown(() => temp.delete(recursive: true));

  /// Three commits on `main`, each holding the package `app` and a file of
  /// its own, the codebase `app` pinned at the last.
  Future<_History> history({String root = '.'}) async {
    final List<Commit> commits = [];
    Commit? parent;
    for (int i = 0; i < 3; i++) {
      parent = await origin.commit(parent, {
        ...packageFiles('app', at: root),
        'only$i.txt': 'commit $i\n',
      });
      commits.add(parent);
    }
    await origin.ref('refs/heads/main', commits.last);
    return (codebaseOf(origin, commits.last, root: root), commits);
  }

  Future<Muster> loaded(List<GitCodebase> codebases, {Runner? by}) async {
    await writeManifest(atRoot(temp), codebases);
    final Load load = await loaderIn(temp, by ?? runner).load();
    return switch (load) {
      Loaded(:final Muster muster) => muster,
      Refused(:final LoadRefusal reason) => fail('refused: $reason'),
    };
  }

  Future<Scratch> scratchOf(
    Muster muster,
    String name, {
    ScratchLock lock = .afresh,
  }) async {
    final ScratchOutcome made = await muster.scratch(.parse(name)!, lock: lock);
    return switch (made) {
      Scratched(:final Scratch scratch) => scratch,
      NotNamed() || NotGit() || ScratchFailed() => fail('$made'),
    };
  }

  test('a consumer checks out older commits in a scratch while its checkout '
      'stays at its pin', () async {
    final (GitCodebase app, List<Commit> commits) = await history();
    final Muster muster = await loaded([app]);
    final Map<String, String> checkout = await filesUnder(
      checkoutAt(temp, 'app'),
    );
    final Scratch scratch = await scratchOf(muster, 'app');
    for (final int i in [0, 1, 0]) {
      expect(await scratch.move(commits[i]), isA<Moved>());
      expect(await filesUnder(scratch.package.path, less: resolveWrites), {
        ...packageFiles('app', locked: false),
        'only$i.txt': 'commit $i\n',
      });
      expect(await resolvedAt(scratch.package.path), isTrue);
      expect(await headOf(scratch.package.path, runner), commits[i].hash);
      expect(await filesUnder(checkoutAt(temp, 'app')), checkout);
      expect(await headOf(checkoutAt(temp, 'app'), runner), app.commit.hash);
    }
    runner.commands.clear();
    expect(
      await loaderIn(temp, runner).load(),
      loadedWith({'app': fetchedAt(checkoutAt(temp, 'app'))}),
    );
    expect(runner.given, isNot(contains(contains('worktree add'))));
    expect(runner.given, isNot(contains(contains('checkout'))));
  });

  test('a scratch is made at its pin, its package at the root inside it, in '
      'a directory of its own under the temporary directory', () async {
    final (GitCodebase app, _) = await history(root: 'packages/app');
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app');
    final String top = p.dirname(p.dirname(scratch.package.path));
    expect(p.isWithin(scratchesIn(temp).path, top), isTrue);
    expect(p.basename(scratch.package.path), 'app');
    expect(await headOf(top, runner), app.commit.hash);
    expect(await filesUnder(top), {
      ...packageFiles('app', at: 'packages/app'),
      'only2.txt': 'commit 2\n',
    });
  });

  test('a scratch under a relative temporary directory is made under the '
      'working directory, and its move resolves', () async {
    final (GitCodebase app, List<Commit> commits) = await history();
    await writeManifest(atRoot(temp), [app]);
    final Muster muster = switch (await loaderIn(
      temp,
      runner,
      root: temp.path,
      scratches: .new('relative', .posix),
    ).load(named: [atRoot(temp)])) {
      Loaded(:final Muster muster) => muster,
      Refused(:final LoadRefusal reason) => fail('refused: $reason'),
    };
    final Scratch scratch = await scratchOf(muster, 'app');
    expect(
      p.isWithin(p.join(temp.path, 'relative'), scratch.package.path),
      isTrue,
    );
    expect(await scratch.move(commits[0]), isA<Moved>());
    expect(await resolvedAt(scratch.package.path), isTrue);
    expect(await scratch.dispose(), isA<Disposed>());
  });

  test('two scratches of one codebase each move apart', () async {
    final (GitCodebase app, List<Commit> commits) = await history();
    final Muster muster = await loaded([app]);
    final Scratch first = await scratchOf(muster, 'app');
    final Scratch second = await scratchOf(muster, 'app');
    expect(first.package.path, isNot(second.package.path));
    expect(await first.move(commits[0]), isA<Moved>());
    expect(await headOf(second.package.path, runner), app.commit.hash);
  });

  test('a move reverts every edit and removes every file the commit lacks, '
      'ignored ones among them', () async {
    final (GitCodebase app, List<Commit> commits) = await history();
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app');
    final String at = scratch.package.path;
    await File(p.join(at, 'only2.txt')).writeAsString('edited\n');
    await File(p.join(at, 'stray.txt')).writeAsString('stray\n');
    await File(p.join(at, '.dart_tool', 'out')).create(recursive: true);
    expect(await scratch.move(commits[1]), isA<Moved>());
    expect(await filesUnder(at, less: resolveWrites), {
      ...packageFiles('app', locked: false),
      'only1.txt': 'commit 1\n',
    });
    expect(await File(p.join(at, '.dart_tool', 'out')).exists(), isFalse);
  });

  test('a move to a commit the clone lacks fetches it first', () async {
    final (GitCodebase app, List<Commit> commits) = await history();
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app');
    final Commit later = await origin.commit(commits.last, {'later.txt': ''});
    await origin.ref('refs/heads/later', later);
    expect(await scratch.move(later), isA<NoPackage>());
    expect(await filesUnder(scratch.package.path), {'later.txt': ''});
  });

  for (final GitLock lock in GitLock.values) {
    // The commit's lock pins `leaf` at 1.0.0, and 1.1.0 is served too, so
    // the version resolved says whether that lock seeded the resolve.
    final (String version, String how) = switch (lock) {
      .commit => ('1.0.0', "seeded by its commit's lock"),
      .kept => ('1.1.0', "its commit's lock set aside"),
    };
    test('a move resolves the package of a codebase whose lock is '
        '`${lock.word}` to $version, $how', () async {
      final PackageServer server = await .start();
      addTearDown(server.close);
      serveLeaf(server, 'leaf', '1.0.0');
      serveLeaf(server, 'leaf', '1.1.0');
      final SpyRunner pub = .new({
        ...hermetic(temp),
        ...pubVariables(temp, server),
      });
      final Commit commit = await origin.commit(null, {
        'pubspec.yaml': hostedPubspec(
          'app',
          '1.0.0',
          dependencies: {'leaf': '^1.0.0'},
        ),
        'pubspec.lock': servedLock('leaf', '1.0.0', server),
      });
      await origin.ref('refs/heads/main', commit);
      final Muster muster = await loaded([
        codebaseOf(origin, commit, lock: lock),
      ], by: pub);
      final Scratch scratch = await scratchOf(muster, 'app');
      expect(await scratch.move(commit), isA<Moved>());
      expect(await resolvedAt(scratch.package.path), isTrue);
      expect(
        await File(scratch.package.lock.path).readAsString(),
        contains('version: "$version"'),
      );
      expect(await scratch.dispose(), isA<Disposed>());
    });
  }

  test("a scratch of a Flutter codebase made on its checkout's lock resolves "
      'by flutter at its pin, and again by flutter after a move', () async {
    final (_, List<Commit> commits) = await history();
    final GitCodebase app = codebaseOf(
      origin,
      commits.last,
      toolchain: .flutter,
    );
    final Muster muster = await loaded([app]);
    // The executable of each resolve given since the last clear.
    List<Executable> resolvedBy() => [
      for (final Command command in runner.commands)
        if (command.arguments.take(2).join(' ') == 'pub get')
          command.executable,
    ];
    runner.commands.clear();
    final Scratch scratch = await scratchOf(muster, 'app', lock: .checkout);
    expect(resolvedBy(), [Executable.flutter]);
    runner.commands.clear();
    expect(await scratch.move(commits.first), isA<Moved>());
    expect(resolvedBy(), [Executable.flutter]);
    expect(await scratch.dispose(), isA<Disposed>());
  }, skip: flutterSkipped);

  test('a move whose resolve a host fails is HostFailed, naming the line '
      'pub wrote, the scratch at the commit', () async {
    final PackageServer server = await .start();
    addTearDown(server.close);
    server.garble('leaf');
    final SpyRunner pub = .new({
      ...hermetic(temp),
      ...pubVariables(temp, server),
    });
    final (GitCodebase app, _) = await history();
    final Commit hosting = await origin.commit(app.commit, {
      'pubspec.yaml': hostedPubspec(
        'app',
        '1.0.0',
        dependencies: {'leaf': '^1.0.0'},
      ),
    });
    await origin.ref('refs/heads/main', hosting);
    final Muster muster = await loaded([app], by: pub);
    final Scratch scratch = await scratchOf(muster, 'app');
    expect(
      await scratch.move(hosting),
      isA<HostFailed>()
          .having(
            (HostFailed h) => h.line,
            'line',
            allOf(
              contains('Got badly formatted response'),
              contains(server.url),
            ),
          )
          .having(
            (HostFailed h) => h.failure.command.executable,
            'executable',
            Executable.dart,
          ),
    );
    expect(await headOf(scratch.package.path, runner), hosting.hash);
    expect(await resolvedAt(scratch.package.path), isFalse);
    expect(await scratch.dispose(), isA<Disposed>());
  });

  for (final (String why, void Function(PackageServer) fault, Matcher said) in [
    (
      'serves an archive its listing\'s hash does not name',
      (PackageServer server) => server.misHash('leaf'),
      equals('Downloaded archive for leaf-1.0.0 had wrong content-hash.'),
    ),
    (
      'serves an archive nothing can extract',
      (PackageServer server) => server.breakArchive('leaf'),
      allOf(
        startsWith('Failed to extract `'),
        contains('leaf-1.0.0.tar.gz`: '),
      ),
    ),
    (
      'names a checksum its archive does not have',
      (PackageServer server) => server.checksum('leaf', 'crc32c=AAAAAA=='),
      allOf(
        startsWith('Package archive for leaf 1.0.0 downloaded from "'),
        contains('has "x-goog-hash: crc32c=0"'),
      ),
    ),
    (
      'names a checksum pub cannot read',
      (PackageServer server) => server.checksum('leaf', 'crc32c=?'),
      equals(
        'Package archive "leaf-1.0.0.tar.gz" has a malformed CRC32C '
        'checksum in its response headers',
      ),
    ),
  ]) {
    test('a move whose host $why is HostFailed, naming the line pub wrote, '
        'the scratch at the commit', () async {
      final PackageServer server = await .start();
      addTearDown(server.close);
      serveLeaf(server, 'leaf', '1.0.0');
      fault(server);
      final SpyRunner pub = .new({
        ...hermetic(temp),
        ...pubVariables(temp, server),
        // pub retries a bad archive with backoff, which tells this test
        // nothing.
        'PUB_MAX_HTTP_RETRIES': '0',
      });
      final (GitCodebase app, _) = await history();
      final Commit hosting = await origin.commit(app.commit, {
        'pubspec.yaml': hostedPubspec(
          'app',
          '1.0.0',
          dependencies: {'leaf': '^1.0.0'},
        ),
      });
      await origin.ref('refs/heads/main', hosting);
      final Muster muster = await loaded([app], by: pub);
      final Scratch scratch = await scratchOf(muster, 'app');
      expect(
        await scratch.move(hosting),
        isA<HostFailed>().having((HostFailed h) => h.line, 'line', said),
      );
      expect(await headOf(scratch.package.path, runner), hosting.hash);
      expect(await resolvedAt(scratch.package.path), isFalse);
      expect(await scratch.dispose(), isA<Disposed>());
    });
  }

  test('a move whose git dependency\'s host refuses its connection is '
      'HostFailed, naming the line git wrote', () async {
    final ServerSocket server = await .bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final Socket client = await .connect(
      InternetAddress.loopbackIPv4,
      server.port,
    );
    addTearDown(client.destroy);
    // The client's own port, which nothing listens on and its connection
    // holds, so every other connection to it is refused.
    final int port = client.port;
    final SpyRunner pub = .new({
      ...hermetic(temp),
      'PUB_CACHE': p.join(temp.path, 'pub-cache'),
      'GIT_TERMINAL_PROMPT': '0',
    });
    final (GitCodebase app, _) = await history();
    final Commit hosting = await origin.commit(app.commit, {
      'pubspec.yaml':
          '${pubspecOf('app')}dependencies:\n'
          '  leaf:\n'
          '    git: http://127.0.0.1:$port/leaf.git\n',
    });
    await origin.ref('refs/heads/main', hosting);
    final Muster muster = await loaded([app], by: pub);
    final Scratch scratch = await scratchOf(muster, 'app');
    expect(
      await scratch.move(hosting),
      isA<HostFailed>().having(
        (HostFailed h) => h.line,
        'line',
        contains('127.0.0.1:$port/leaf.git'),
      ),
    );
    expect(await headOf(scratch.package.path, runner), hosting.hash);
    expect(await scratch.dispose(), isA<Disposed>());
  });

  test('a move whose resolve cannot start its toolchain is MoveFailed for '
      'Unstartable, the scratch at the commit', () async {
    final (GitCodebase app, List<Commit> commits) = await history();
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app');
    runner.before = (Command command) async {
      if (command.executable == .dart) {
        throw const StoreFault(Unstartable(.dart));
      }
    };
    expect(
      await scratch.move(commits.first),
      isA<MoveFailed>().having(
        (MoveFailed m) => m.failure,
        'failure',
        isA<Unstartable>().having(
          (Unstartable u) => u.executable,
          'executable',
          Executable.dart,
        ),
      ),
    );
    expect(await headOf(scratch.package.path, runner), commits.first.hash);
    expect(await scratch.dispose(), isA<Disposed>());
  });

  test('a move whose resolve cannot write its seed lock is MoveFailed for '
      'StoreFailed, the scratch at the commit', () async {
    final (GitCodebase app, List<Commit> commits) = await history();
    // A directory where the checkout's lock is written, so the write fails.
    final Commit blocked = await origin.commit(commits.last, {
      ...packageFiles('app', locked: false),
      'pubspec.lock/kept.txt': '',
    });
    await origin.ref('refs/heads/main', blocked);
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app', lock: .checkout);
    expect(
      await scratch.move(blocked),
      isA<MoveFailed>().having(
        (MoveFailed m) => m.failure,
        'failure',
        isA<StoreFailed>(),
      ),
    );
    expect(await headOf(scratch.package.path, runner), blocked.hash);
    expect(await scratch.dispose(), isA<Disposed>());
  });

  test('a move to a commit on none of its branches or tags fails as '
      'PinMissing, the scratch where it was', () async {
    final (GitCodebase app, _) = await history();
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app');
    final Commit stray = await origin.commit(null, {'stray.txt': ''});
    expect(
      await scratch.move(stray),
      isA<MoveFailed>().having(
        (MoveFailed m) => m.failure,
        'failure',
        isA<PinMissing>().having((PinMissing m) => m.commit, 'commit', stray),
      ),
    );
    expect(await headOf(scratch.package.path, runner), app.commit.hash);
  });

  test('a disposal removes the scratch and its clone keeps no record of it, '
      'and a second disposal removes nothing', () async {
    final (GitCodebase app, _) = await history();
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app');
    expect(await scratch.dispose(), isA<Disposed>());
    expect(await Directory(scratch.package.path).exists(), isFalse);
    expect(await worktreesOf(cloneOf(temp, app), runner), [
      await resolvedCheckout(temp, 'app'),
    ]);
    expect(await scratch.dispose(), isA<Disposed>());
  });

  test('a scratch deleted by hand is disposed of, its record pruned', () async {
    final (GitCodebase app, _) = await history();
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app');
    await Directory(scratch.package.path).delete(recursive: true);
    expect(await scratch.dispose(), isA<Disposed>());
    expect(await worktreesOf(cloneOf(temp, app), runner), [
      await resolvedCheckout(temp, 'app'),
    ]);
  });

  test('a disposal that cannot delete the scratch fails as StoreFailed, and '
      'one that can after is Disposed', () async {
    if (await skippedUnlessModesDeny(temp)) {
      return;
    }
    final (GitCodebase app, _) = await history();
    final Muster muster = await loaded([app]);
    final Scratch scratch = await scratchOf(muster, 'app');
    final Directory locked = await .new(
      p.join(scratch.package.path, 'locked'),
    ).create();
    await File(p.join(locked.path, 'kept.txt')).writeAsString('');
    await chmod('500', locked);
    try {
      expect(
        await scratch.dispose(),
        isA<DisposalFailed>().having(
          (DisposalFailed d) => d.failure,
          'failure',
          isA<StoreFailed>(),
        ),
      );
    } finally {
      await chmod('700', locked);
    }
    expect(await scratch.dispose(), isA<Disposed>());
    expect(await Directory(scratch.package.path).exists(), isFalse);
  });

  test(
    'a disposal whose prune cannot start git fails as Unstartable',
    () async {
      final (GitCodebase app, _) = await history();
      final Muster muster = await loaded([app]);
      final Scratch scratch = await scratchOf(muster, 'app');
      runner.before = (Command command) async {
        if (command.arguments.contains('prune')) {
          throw const StoreFault(Unstartable(.git));
        }
      };
      expect(
        await scratch.dispose(),
        isA<DisposalFailed>().having(
          (DisposalFailed d) => d.failure,
          'failure',
          isA<Unstartable>(),
        ),
      );
    },
  );

  test('a name no codebase of the load bears is NotNamed', () async {
    final (GitCodebase app, _) = await history();
    final Muster muster = await loaded([app]);
    expect(
      await muster.scratch(.parse('other')!),
      isA<NotNamed>().having(
        (NotNamed n) => n.name,
        'name',
        CodebaseName.parse('other'),
      ),
    );
  });

  test('a scratch is made whatever the checkout gave, its clone made where '
      'the cache lacks it', () async {
    final (GitCodebase app, _) = await history();
    final Commit unlocked = await origin.commit(
      null,
      packageFiles('app', locked: false),
    );
    await origin.ref('refs/heads/unlocked', unlocked);
    final Muster muster = await loaded([
      codebaseOf(origin, unlocked, name: 'bare'),
      app,
    ]);
    await Directory(cloneOf(temp, app).path).delete(recursive: true);
    final Scratch scratch = await scratchOf(muster, 'bare');
    expect(await headOf(scratch.package.path, runner), unlocked.hash);
  });

  test('a scratch whose pin is on none of its branches or tags fails as '
      'PinMissing, leaving no directory', () async {
    final Commit stray = await origin.commit(null, packageFiles('app'));
    final Muster muster = await loaded([codebaseOf(origin, stray)]);
    expect(
      await muster.scratch(.parse('app')!),
      isA<ScratchFailed>().having(
        (ScratchFailed s) => s.failure,
        'failure',
        isA<PinMissing>(),
      ),
    );
    expect(await scratchesLeft(temp), isEmpty);
  });

  test('a scratch whose URL is no repo fails as CommandFailed, leaving no '
      'directory', () async {
    final (GitCodebase app, _) = await history();
    final Muster muster = await loaded([
      (
        name: app.name,
        url: .parse(p.join(temp.path, 'nowhere'))!,
        commit: app.commit,
        root: app.root,
        lock: app.lock,
        toolchain: app.toolchain,
      ),
    ]);
    expect(
      await muster.scratch(app.name),
      isA<ScratchFailed>().having(
        (ScratchFailed s) => s.failure,
        'failure',
        isA<CommandFailed>(),
      ),
    );
    expect(await scratchesLeft(temp), isEmpty);
  });

  test('a scratch that cannot start git fails as Unstartable', () async {
    final (GitCodebase app, _) = await history();
    final Muster muster = await loaded([app], by: unstartableIn(temp));
    expect(
      await muster.scratch(app.name),
      isA<ScratchFailed>().having(
        (ScratchFailed s) => s.failure,
        'failure',
        isA<Unstartable>().having(
          (Unstartable u) => u.executable,
          'executable',
          Executable.git,
        ),
      ),
    );
    expect(await scratchesLeft(temp), isEmpty);
  });

  test('a scratch whose temporary directory cannot be made fails as '
      'StoreFailed', () async {
    final (GitCodebase app, _) = await history();
    final Muster muster = await loaded([app]);
    await File(scratchesIn(temp).path).writeAsString('');
    expect(
      await muster.scratch(app.name),
      isA<ScratchFailed>().having(
        (ScratchFailed s) => s.failure,
        'failure',
        isA<StoreFailed>(),
      ),
    );
  });

  test("a scratch waits on a load's claim on its clone", () async {
    final (GitCodebase app, _) = await history();
    final Completer<void> waiting = .new();
    await writeManifest(atRoot(temp), [app]);
    final Load load = await loaderIn(
      temp,
      runner,
      claims: waitingInto(waiting),
    ).load();
    final Muster muster = (load as Loaded).muster;
    runner.commands.clear();
    late final Future<ScratchOutcome> made;
    await Claims(testLocker).holding(cloneOf(temp, app).claim, () async {
      made = muster.scratch(app.name);
      await waiting.future;
      expect(runner.given, isNot(contains(contains('worktree add'))));
    });
    expect(await made, isA<Scratched>());
  });
}
