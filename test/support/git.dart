import 'dart:io';

import 'package:muster/src/model/cache_directory.dart';
import 'package:muster/src/model/commit.dart';
import 'package:muster/src/store/cache.dart';
import 'package:muster/src/store/claims.dart';
import 'package:muster/src/store/ran.dart';
import 'package:muster/src/store/runner.dart';
import 'package:path/path.dart' as p;

import 'host.dart';
import 'locker.dart';

/// A directory of a test's own, deleted when [body] is done with it.
Future<T> inTemp<T>(Future<T> Function(Directory temp) body) async {
  final Directory temp = await .systemTemp.createTemp('muster-');
  try {
    return await body(temp);
  } finally {
    await temp.delete(recursive: true);
  }
}

/// The path in [temp] of a file of git configuration, for a test's git to
/// read as the user's own.
String gitConfigIn(Directory temp) => p.join(temp.path, 'gitconfig');

/// The environment a test's git runs under, in [temp]: the test process's
/// own, with no system's configuration read and the user's read from
/// [gitConfigIn], made to trust every repo's owner and to hold nothing more,
/// and an author and committer named, so a fixture's commits stand alike on
/// every machine.
///
/// Trusting every owner keeps a toolchain's own git working as any user, an
/// SDK another user installed among it, which a system's configuration
/// trusts where it is read and none is here.
Map<String, String> hermetic(Directory temp) {
  final File config = .new(gitConfigIn(temp))
    ..writeAsStringSync('[safe]\n\tdirectory = *\n');
  return {
    ...Platform.environment,
    'GIT_CONFIG_GLOBAL': config.path,
    'GIT_CONFIG_NOSYSTEM': '1',
    'GIT_AUTHOR_NAME': 'muster',
    'GIT_AUTHOR_EMAIL': 'muster@example.com',
    'GIT_COMMITTER_NAME': 'muster',
    'GIT_COMMITTER_EMAIL': 'muster@example.com',
  };
}

/// A runner in [temp] that can start no process, since its `PATH` holds no
/// executable.
Runner unstartableIn(Directory temp) =>
    .new({...hermetic(temp), 'PATH': '/muster-no-such-directory'}, host);

/// The cache a test's clones go into in [temp].
CacheDirectory cacheDirectoryIn(Directory temp) =>
    .of((variables: {'MUSTER_CACHE': p.join(temp.path, 'cache')}, os: .posix))!;

/// A cache in [cacheDirectoryIn], its git run by [runner] and its claims
/// tried in [claims].
Cache cacheIn(Directory temp, Runner runner, [Claims? claims]) =>
    .new(cacheDirectoryIn(temp), runner, claims ?? .new(testLocker));

/// Whether the repo at [gitDir] holds [commit] as a commit, read by [runner].
Future<bool> holds(String gitDir, Commit commit, Runner runner) async {
  final Ran ran = await runner.run(
    (
      executable: .git,
      arguments: ['--git-dir=$gitDir', 'cat-file', '-t', commit.hash],
    ),
    exits: const {0, 128},
  );
  return ran.exitCode == 0 && ran.stdout.trim() == 'commit';
}
