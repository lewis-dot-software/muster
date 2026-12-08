import '../model/clone_path.dart';
import '../model/command.dart';
import '../model/commit.dart';
import '../model/fetch_outcome.dart';
import '../model/git_codebase.dart';
import '../model/read_changed.dart';
import '../model/read_commits.dart';
import '../model/read_parents.dart';
import '../model/repo_path.dart';
import 'cache.dart';
import 'claims.dart';
import 'git_on.dart';
import 'ran.dart';
import 'runner.dart';
import 'store_fault.dart';

/// The histories of the clones in a [Cache], read by git through a
/// [Runner], each clone brought to its pin under its claim in [Claims].
///
/// A read takes no claim, since it names its commits by full hash and
/// never by a ref, a fetch moves refs and adds objects alone, and git reads
/// a repo beside a fetch into it.
class Histories {
  /// The histories of the clones in [_cache], their git run by [_runner],
  /// and every clone brought to its pin under its claim in [_claims].
  Histories(this._cache, this._runner, this._claims);

  final Cache _cache;

  final Runner _runner;

  final Claims _claims;

  /// The clone of [codebase], holding its pin: cloned where the cache has
  /// none and fetched where it lacks the pin, under the clone's claim.
  ///
  /// Throws a [StoreFault] of [PinMissing] where the clone cannot reach the
  /// pin, of [CommandFailed] or [Unstartable] where git fails, and of
  /// [StoreFailed] where a file act does, a claim's among them.
  Future<ClonePath> open(GitCodebase codebase) => _claims.holding(
    ClonePath.of(_cache.directory, codebase.url).claim,
    () => _cache.clone(codebase.url, codebase.commit),
  );

  /// [pin] and each commit it descends from in [clone], or of those the ones
  /// that touch any of [touching] where it is given, none before a commit
  /// that descends from it, the first [count] alone where it is given.
  ///
  /// Throws a [StoreFault] of [CommandFailed] where git fails or writes what
  /// names no commit, and of [Unstartable] where it cannot start.
  Future<List<Commit>> commits(
    ClonePath clone,
    Commit pin, {
    Set<RepoPath>? touching,
    int? count,
  }) async {
    final Command command = gitOn(clone, [
      '--literal-pathspecs',
      'rev-list',
      '--topo-order',
      if (count != null) '--max-count=$count',
      '--end-of-options',
      pin.hash,
      if (touching != null) ...[
        '--',
        for (final RepoPath path in touching) path.path,
      ],
    ]);
    final Ran ran = await _runner.run(command);
    return readCommits(ran.stdout) ?? (throw _unread(command, ran));
  }

  /// The parents of [commit] in [clone], in order.
  ///
  /// Throws a [StoreFault] of [CommandFailed] where git fails, as it does on
  /// a commit [clone] lacks, or writes other than [commit] and its parents,
  /// as it does for a hash that names no commit, and of [Unstartable] where
  /// it cannot start.
  Future<List<Commit>> parents(ClonePath clone, Commit commit) async {
    final Command command = gitOn(clone, [
      'rev-list',
      '--parents',
      '--no-walk',
      '--end-of-options',
      commit.hash,
    ]);
    final Ran ran = await _runner.run(command);
    return readParents(commit, ran.stdout) ?? (throw _unread(command, ran));
  }

  /// Every path whose file differs between the trees of [before] and
  /// [after] in [clone], one added, removed or changed in mode or contents,
  /// and a renamed one as both its paths.
  ///
  /// Throws a [StoreFault] of [CommandFailed] where git fails, as it does on
  /// a commit [clone] lacks, or writes what muster cannot read, and of
  /// [Unstartable] where it cannot start.
  Future<Set<RepoPath>> changed(
    ClonePath clone,
    Commit before,
    Commit after,
  ) async {
    final Command command = gitOn(clone, [
      'diff-tree',
      '-r',
      '-z',
      '--name-only',
      '--no-renames',
      '--end-of-options',
      before.hash,
      after.hash,
    ]);
    final Ran ran = await _runner.run(command);
    return readChanged(ran.stdout) ?? (throw _unread(command, ran));
  }
}

/// The fault of [command], which wrote in [ran] what muster could not read.
StoreFault _unread(Command command, Ran ran) =>
    .new(CommandFailed(command, ran.exitCode, ran.stdout, ran.stderr));
