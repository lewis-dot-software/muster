import 'dart:io';

import 'package:muster/src/model/clone_path.dart';
import 'package:muster/src/model/commit.dart';
import 'package:muster/src/model/fetch_outcome.dart';
import 'package:muster/src/store/cache.dart';
import 'package:test/test.dart';

import '../support/faults.dart';
import '../support/git.dart';
import '../support/origin.dart';
import '../support/spy_runner.dart';

void main() {
  late Directory temp;
  late SpyRunner runner;
  late Origin origin;
  late Cache cache;

  setUp(() async {
    temp = await .systemTemp.createTemp('muster-');
    runner = .new(hermetic(temp));
    origin = await .make(temp, runner);
    cache = cacheIn(temp, runner);
  });

  tearDown(() => temp.delete(recursive: true));

  /// A commit on `main`, at its tip.
  Future<Commit> onMain([Commit? parent]) async {
    final Commit commit = await origin.commit(parent);
    await origin.ref('refs/heads/main', commit);
    return commit;
  }

  /// Runs git's collection on [clone] as `gc --auto` does once every
  /// unreachable object is past `gc.pruneExpire`.
  Future<void> collect(ClonePath clone) => runner.run((
    executable: .git,
    arguments: ['--git-dir=${clone.path}', 'gc', '--quiet', '--prune=now'],
  ));

  test('a pin its URL dropped stays in its clone after a fetch and git\'s '
      'collection', () async {
    final Commit pin = await onMain();
    await cache.clone(origin.url, pin);
    final Commit rewritten = await onMain();
    final ClonePath clone = await cache.clone(origin.url, rewritten);
    await collect(clone);
    expect(await holds(clone.path, pin, runner), isTrue);
    runner.commands.clear();
    expect(await cache.clone(origin.url, pin), clone);
    expect(runner.fetched, isFalse);
  });

  test('a commit reached alone, its URL dropping it, is collected and then '
      'missing', () async {
    final Commit pin = await onMain();
    final Commit reached = await onMain(pin);
    await cache.reaching(origin.url, reached);
    final Commit rewritten = await onMain(pin);
    final ClonePath clone = await cache.clone(origin.url, rewritten);
    await collect(clone);
    expect(await holds(clone.path, reached, runner), isFalse);
    await expectLater(
      cache.reaching(origin.url, reached),
      throwsA(storeFault(isA<PinMissing>())),
    );
  });
}
