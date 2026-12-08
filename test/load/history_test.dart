import 'dart:async';
import 'dart:io';

import 'package:muster/muster.dart';
import 'package:muster/src/store/runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/apart.dart';
import '../support/contender.dart';
import '../support/git.dart';
import '../support/hosted.dart';
import '../support/loads.dart';
import '../support/manifests.dart';
import '../support/origin.dart';
import '../support/outcome_case.dart';
import '../support/package_server.dart';
import '../support/packages.dart';
import '../support/spy_runner.dart';
import '../support/waiting_into.dart';
import '../support/write_file.dart';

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

  Future<Muster> loaded(List<GitCodebase> codebases, {Runner? by}) async {
    await writeManifest(atRoot(temp), codebases);
    return switch (await loaderIn(temp, by ?? runner).load()) {
      Loaded(:final Muster muster) => muster,
      Refused(:final LoadRefusal reason) => fail('refused: $reason'),
    };
  }

  Future<History> historyOf(Muster muster, String name) async {
    final HistoryOutcome opened = await muster.history(.parse(name)!);
    return switch (opened) {
      HistoryOpened(:final History history) => history,
      HistoryNotNamed() ||
      HistoryNotGit() ||
      HistoryFailed() => fail('$opened'),
    };
  }

  T readOf<T>(HistoryRead<T> read) => switch (read) {
    Read(:final T value) => value,
    ReadFailed(:final ActFailure failure) => fail('$failure'),
  };

  RepoPath path(String text) => .parse(text)!;

  test('a history lists its pin and every commit it descends from, the pin '
      'first and each before its parents, the first count alone where one '
      'is given', () async {
    final Commit root = await origin.commit(null, packageFiles('app'));
    final Commit left = await origin.commit(root, {
      ...packageFiles('app'),
      'left.txt': 'left\n',
    });
    final Commit right = await origin.commit(root, {
      ...packageFiles('app'),
      'right.txt': 'right\n',
    });
    final Commit merged = await origin.merge(
      [left, right],
      {...packageFiles('app'), 'left.txt': 'left\n', 'right.txt': 'right\n'},
    );
    final Commit pin = await origin.commit(merged, packageFiles('app'));
    // A commit past the pin, which no history up to the pin holds.
    await origin.ref('refs/heads/main', await origin.commit(pin));
    final History history = await historyOf(
      await loaded([codebaseOf(origin, pin)]),
      'app',
    );
    final List<Commit> commits = readOf(await history.commits());
    expect(commits, hasLength(5));
    expect(commits.take(2), [pin, merged]);
    expect(commits.skip(2).take(2), unorderedEquals([left, right]));
    expect(commits.last, root);
    expect(readOf(await history.commits(count: 2)), [pin, merged]);
    expect(readOf(await history.commits(count: 0)), isEmpty);
  });

  test("a commit's parents are listed in order, none for a root commit and "
      "a merge's first parent first", () async {
    final Commit root = await origin.commit(null, packageFiles('app'));
    final Commit left = await origin.commit(root, packageFiles('app'));
    final Commit right = await origin.commit(root, {
      ...packageFiles('app'),
      'right.txt': 'right\n',
    });
    final Commit merged = await origin.merge(
      [right, left],
      {...packageFiles('app'), 'right.txt': 'right\n'},
    );
    await origin.ref('refs/heads/main', merged);
    final History history = await historyOf(
      await loaded([codebaseOf(origin, merged)]),
      'app',
    );
    expect(readOf(await history.parents(root)), isEmpty);
    expect(readOf(await history.parents(left)), [root]);
    expect(readOf(await history.parents(merged)), [right, left]);
  });

  test('the commits touching paths are those that change a file under any '
      'of them, none for no path and every one for the top', () async {
    final List<Commit> commits = [];
    for (final Map<String, String> files in [
      {'lib/a.dart': 'a 0\n', 'lib/b/c.dart': 'c 0\n', 'x*': '0\n'},
      {'lib/a.dart': 'a 1\n', 'lib/b/c.dart': 'c 0\n', 'x*': '0\n'},
      {'lib/a.dart': 'a 1\n', 'lib/b/c.dart': 'c 1\n', 'x*': '0\n'},
      {'lib/a.dart': 'a 1\n', 'lib/b/c.dart': 'c 1\n', 'x*': '1\n'},
      {'lib/a.dart': 'a 1\n', 'lib/b/c.dart': 'c 1\n', 'x*': '1\n', 'xy': ''},
    ]) {
      commits.add(
        await origin.commit(commits.lastOrNull, {
          ...packageFiles('app'),
          ...files,
        }),
      );
    }
    await origin.ref('refs/heads/main', commits.last);
    final History history = await historyOf(
      await loaded([codebaseOf(origin, commits.last)]),
      'app',
    );
    expect(readOf(await history.touching({path('lib/a.dart')})), [
      commits[1],
      commits[0],
    ]);
    expect(readOf(await history.touching({path('lib/b')})), [
      commits[2],
      commits[0],
    ]);
    expect(
      readOf(await history.touching({path('lib/a.dart'), path('lib/b')})),
      [commits[2], commits[1], commits[0]],
    );
    // A path holding a glob's character names that path alone, never `xy`.
    expect(readOf(await history.touching({path('x*')})), [
      commits[3],
      commits[0],
    ]);
    expect(readOf(await history.touching({path('lib')}, count: 1)), [
      commits[2],
    ]);
    expect(
      readOf(await history.touching({.of(.top)})),
      commits.reversed.toList(),
    );
    runner.commands.clear();
    expect(readOf(await history.touching({})), isEmpty);
    expect(runner.commands, isEmpty);
  });

  test('the paths two commits differ in are those added, removed or changed '
      'in mode or contents, a renamed one as both its paths', () async {
    final Commit before = await origin.commit(null, {
      'kept.txt': 'kept\n',
      'changed.txt': 'before\n',
      'removed.txt': 'removed\n',
      'lib/moved.dart': 'moved\n',
    });
    final Commit after = await origin.commit(before, {
      'kept.txt': 'kept\n',
      'changed.txt': 'after\n',
      'added/deep/file.txt': 'added\n',
      'lib/renamed.dart': 'moved\n',
    });
    await origin.ref('refs/heads/main', after);
    final History history = await historyOf(
      await loaded([codebaseOf(origin, after)]),
      'app',
    );
    final Set<RepoPath> changed = {
      for (final String text in [
        'changed.txt',
        'removed.txt',
        'added/deep/file.txt',
        'lib/moved.dart',
        'lib/renamed.dart',
      ])
        path(text),
    };
    expect(readOf(await history.changed(before, after)), changed);
    expect(readOf(await history.changed(after, before)), changed);
    expect(readOf(await history.changed(after, after)), isEmpty);
  });

  test('a commit the clone lacks is a ReadFailed carrying git\'s failure, '
      'and a negative count is a bug', () async {
    final Commit pin = await origin.commit(null, packageFiles('app'));
    await origin.ref('refs/heads/main', pin);
    final History history = await historyOf(
      await loaded([codebaseOf(origin, pin)]),
      'app',
    );
    final Commit lacked = .parse('1' * 40)!;
    for (final HistoryRead<Object> read in [
      await history.parents(lacked),
      await history.changed(pin, lacked),
    ]) {
      expect(
        read,
        isA<ReadFailed<Object>>().having(
          (ReadFailed<Object> r) => r.failure,
          'failure',
          isA<CommandFailed>().having(
            (CommandFailed c) => c.exitCode,
            'exitCode',
            isNot(0),
          ),
        ),
      );
    }
    expect(() => history.commits(count: -1), throwsRangeError);
    expect(() => history.touching({path('lib')}, count: -1), throwsRangeError);
  });

  test("a history opens on a clone the load did not leave, cloning it, and "
      'reads past an object directory its environment names', () async {
    final Commit first = await origin.commit(null, packageFiles('app'));
    final Commit pin = await origin.commit(first, packageFiles('app'));
    await origin.ref('refs/heads/main', pin);
    final Origin other = await .make(
      await .new(p.join(temp.path, 'other')).create(),
      runner,
    );
    await other.ref('refs/heads/main', await other.commit());
    final GitCodebase app = codebaseOf(origin, pin);
    final Muster muster = await loaded(
      [app],
      by: SpyRunner({
        ...hermetic(temp),
        'GIT_OBJECT_DIRECTORY': p.join(other.directory.path, 'objects'),
      }),
    );
    await Directory(cloneOf(temp, app).path).delete(recursive: true);
    final History history = await historyOf(muster, 'app');
    expect(readOf(await history.commits()), [pin, first]);
    expect(await holds(cloneOf(temp, app).path, pin, runner), isTrue);
  });

  test('a history of a name no codebase bears is HistoryNotNamed, of a '
      'hosted codebase HistoryNotGit, each starting no process', () async {
    final PackageServer server = await .start();
    addTearDown(server.close);
    final SpyRunner spy = .new({
      ...hermetic(temp),
      ...pubVariables(temp, server),
    });
    final Commit pin = await origin.commit(null, packageFiles('app'));
    await origin.ref('refs/heads/main', pin);
    await writeFile(
      atRoot(temp),
      renderManifest([
        entryOf(codebaseOf(origin, pin)),
        hostedEntryOf(hostedOf('lib', name: 'lib')),
      ]),
    );
    final Muster muster = switch (await loaderIn(temp, spy).load()) {
      Loaded(:final Muster muster) => muster,
      Refused(:final LoadRefusal reason) => fail('refused: $reason'),
    };
    spy.commands.clear();
    expect(
      await muster.history(.parse('gone')!),
      isA<HistoryNotNamed>().having(
        (HistoryNotNamed n) => n.name,
        'name',
        CodebaseName.parse('gone'),
      ),
    );
    expect(
      await muster.history(.parse('lib')!),
      isA<HistoryNotGit>().having(
        (HistoryNotGit n) => n.name,
        'name',
        CodebaseName.parse('lib'),
      ),
    );
    expect(spy.commands, isEmpty);
  });

  test('a history whose pin its URL no longer reaches is HistoryFailed with '
      'PinMissing, and one whose git cannot start with Unstartable', () async {
    final Commit pin = await origin.commit(null, packageFiles('app'));
    await origin.ref('refs/heads/main', pin);
    final GitCodebase app = codebaseOf(origin, pin);
    final Muster muster = await loaded([app]);
    await Directory(cloneOf(temp, app).path).delete(recursive: true);
    await origin.ref('refs/heads/main', await origin.commit());
    expect(
      await muster.history(app.name),
      isA<HistoryFailed>().having(
        (HistoryFailed f) => f.failure,
        'failure',
        isA<PinMissing>().having((PinMissing m) => m.commit, 'commit', pin),
      ),
    );
    final Muster unstartable = await loaded([app], by: unstartableIn(temp));
    expect(
      await unstartable.history(app.name),
      isA<HistoryFailed>().having(
        (HistoryFailed f) => f.failure,
        'failure',
        isA<Unstartable>(),
      ),
    );
  });

  for (final Apart apart in Apart.values) {
    test("a history's opening waits on a load's claim on its clone, in "
        'apart ${apart.name}, running no command until the load lets it '
        'go', () async {
      final Commit pin = await origin.commit(null, packageFiles('app'));
      await origin.ref('refs/heads/main', pin);
      final GitCodebase app = codebaseOf(origin, pin);
      final String manifest = atRoot(temp);
      await writeManifest(manifest, [app]);
      final Completer<void> waiting = .new();
      final Muster muster = switch (await loaderIn(
        temp,
        runner,
        claims: waitingInto(waiting),
      ).load()) {
        Loaded(:final Muster muster) => muster,
        Refused(:final LoadRefusal reason) => fail('refused: $reason'),
      };
      final String other = p.join(temp.path, 'other');
      final Contender load = await .loading(
        apart,
        root: other,
        variables: loadEnvironment(temp).variables,
        manifests: [manifest],
        pause: .clone,
      );
      await load.told(.paused);
      runner.commands.clear();
      final Future<HistoryOutcome> opened = muster.history(app.name);
      await waiting.future;
      expect(runner.given, isEmpty);
      await load.tell(.go);
      expect(await opened, isA<HistoryOpened>());
      expect(await load.done(), {
        'app': (
          outcome: OutcomeCase.fetched,
          path: p.join(other, '.dart_tool', 'muster', 'app'),
        ),
      });
      await load.end();
    });
  }
}
