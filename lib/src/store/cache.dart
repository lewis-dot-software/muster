import 'dart:io';

import '../model/cache_directory.dart';
import '../model/choose_clone_step.dart';
import '../model/clone_path.dart';
import '../model/clone_state.dart';
import '../model/commit.dart';
import '../model/fetch_outcome.dart';
import '../model/git_url.dart';
import 'claims.dart';
import 'file_act.dart';
import 'git_on.dart';
import 'ran.dart';
import 'remove_directory.dart';
import 'runner.dart';
import 'store_fault.dart';

/// The cache's clones, one bare clone per git URL with its whole history,
/// made and fetched through a [Runner], each temporary clone left by a make cut
/// short removed once no hold has its clone's claim in [Claims].
class Cache {
  /// The clones in [directory], their git run by [_runner], and the claims
  /// on them tried in [_claims].
  Cache(this.directory, this._runner, this._claims);

  /// The directory the clones stand in.
  final CacheDirectory directory;

  final Runner _runner;

  final Claims _claims;

  /// The clone of [url], holding [pin] as [reaching] brings it, and keeping
  /// it by a ref of its own, `refs/muster/pins/<hash>`, which no fetch
  /// prunes, so git's collection keeps [pin] after the URL drops it. Its
  /// caller holds the claim on [url]'s clone.
  ///
  /// Throws a [StoreFault] as [reaching] does, and of [CommandFailed] or
  /// [Unstartable] where git fails to write the ref.
  Future<ClonePath> clone(GitUrl url, Commit pin) async {
    final ClonePath clone = await reaching(url, pin);
    await _runner.run(
      gitOn(clone, ['update-ref', 'refs/muster/pins/${pin.hash}', pin.hash]),
    );
    return clone;
  }

  /// The clone of [url], holding [commit]: cloned where the cache has none,
  /// then fetched, every branch and tag, only where it lacks [commit], each
  /// ref the URL no longer has pruned, so a branch deleted there never blocks
  /// one named under it. It keeps no ref of its own for [commit], so the
  /// clone holds it only while a branch, a tag, a worktree or a pin reaches
  /// it, or until git collects it. Its caller holds the claim on [url]'s
  /// clone.
  ///
  /// A new clone is made in a temporary clone its make alone names and moved
  /// into place, and a git that a make cut short left running empties no
  /// later make's when it ends. A clone that fails removes its temporary
  /// clone, and where that removal fails too, the temporary clone stays
  /// until a later call removes it. It takes its object format from [url]'s
  /// repo. A URL that is a path is cloned as any other is, so the clone holds
  /// what its branches and tags reach alone.
  ///
  /// Every temporary clone in the cache is removed first, each of [url]'s
  /// clone and each of another clone whose claim no other hold has, so one
  /// left by a make cut short goes at the next call. One whose claim is
  /// held, a make's in flight, is left to it, and never waited on.
  ///
  /// Throws a [StoreFault] of [PinMissing] where the fetch leaves the clone
  /// lacking [commit], of [CommandFailed] or [Unstartable] where git fails, and
  /// of [StoreFailed] where a file act does, a removal or a claim's among
  /// them.
  Future<ClonePath> reaching(GitUrl url, Commit commit) async {
    final ClonePath clone = .of(directory, url);
    await _sweep(clone);
    CloneState state = await fileAct(clone.path, Directory(clone.path).exists)
        ? await _state(clone, commit)
        : .missing;
    bool fetched = false;
    // Only the first read can find the clone missing, so the loop clones and
    // fetches once each at most.
    while (true) {
      switch (chooseCloneStep(state, fetched: fetched)) {
        case .clone:
          await _make(clone, url);
        case .fetch:
          await _runner.run(
            gitOn(clone, ['fetch', '--prune', url.url, ..._everyBranchAndTag]),
          );
          fetched = true;
        case .use:
          return clone;
        case .pinMissing:
          throw StoreFault(PinMissing(url, commit));
      }
      state = await _state(clone, commit);
    }
  }

  /// Removes every temporary clone in the cache whose clone's claim no other
  /// hold has, and each of [own], whose claim the caller holds.
  Future<void> _sweep(ClonePath own) async {
    final List<_Left> left = await fileAct(directory.path, () async {
      final Directory cache = .new(directory.path);
      if (!await cache.exists()) {
        return const [];
      }
      return [
        await for (final FileSystemEntity entity in cache.list())
          if (ClonePath.ofTemporary(
                directory,
                directory.os.paths.basename(entity.path),
              )
              case final ClonePath clone)
            (clone: clone, path: entity.path),
      ];
    });
    for (final (:ClonePath clone, :String path) in left) {
      if (clone == own) {
        await removeDirectory(path);
      } else {
        await _claims.holdingIfFree(clone.claim, () => removeDirectory(path));
      }
    }
  }

  Future<void> _make(ClonePath clone, GitUrl url) async {
    final Directory made = await fileAct(directory.path, () async {
      final Directory cache = await .new(
        directory.path,
      ).create(recursive: true);
      return cache.createTemp(ClonePath.temporaryPrefix(url));
    });
    try {
      await _runner.run((
        executable: .git,
        arguments: [
          'clone',
          '--quiet',
          '--bare',
          '--no-local',
          url.url,
          made.path,
        ],
      ));
      await fileAct(made.path, () => made.rename(clone.path));
    } on StoreFault {
      try {
        await removeDirectory(made.path);
      } on StoreFault {
        // The clone's own failure is the one its caller acts on. A temporary
        // clone the removal leaves goes at the cache's next clone.
      }
      rethrow;
    }
  }

  /// What [clone], which is there, holds of [pin]: holding it as a commit,
  /// or lacking it. A hash git peels to another, as it does an annotated
  /// tag's, is held by no commit.
  Future<CloneState> _state(ClonePath clone, Commit pin) async {
    final Ran ran = await _runner.run(
      gitOn(clone, [
        'rev-parse',
        '--verify',
        '--quiet',
        '--end-of-options',
        '${pin.hash}^{commit}',
      ]),
      exits: const {0, 1},
    );
    return ran.exitCode == 0 && ran.stdout.trim() == pin.hash
        ? .holding
        : .lacking;
  }
}

/// The refspecs a fetch carries, since a bare clone keeps none of its own.
const List<String> _everyBranchAndTag = [
  '+refs/heads/*:refs/heads/*',
  '+refs/tags/*:refs/tags/*',
];

/// A temporary clone in the cache: the `clone` it is made for, and its
/// `path`.
typedef _Left = ({ClonePath clone, String path});
