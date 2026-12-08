import '../model/codebase.dart';
import '../model/codebase_name.dart';
import '../model/git_codebase.dart';
import '../model/locks_directory.dart';
import '../model/manifest_entry.dart';
import '../model/move_seed.dart';
import '../model/scratch_lock.dart';
import '../model/scratch_path.dart';
import '../store/scratches.dart';
import '../store/store_fault.dart';
import 'load.dart';
import 'process_loads.dart';
import 'scratch.dart';
import 'scratch_outcome.dart';

/// muster's entry: the load of a consumer's codebases, and the scratches a
/// consumer moves off their pins.
final class Muster {
  Muster._(this._codebases, this._scratches);

  final Map<CodebaseName, ManifestEntry> _codebases;

  final Scratches _scratches;

  /// Brings every codebase the consumer's manifests name to its pin in a
  /// checkout under [root], resolved, and gives each its outcome.
  ///
  /// The manifests are the [manifests] given where any is, and else the
  /// `muster.yaml` at [root] and every path `MUSTER_MANIFESTS` lists. [root]
  /// is the working directory where it is left out, and a relative path,
  /// [root] among them, is read against the working directory.
  ///
  /// The environment, the system, the working directory and the temporary
  /// directory are read once, here, and every process the load and its
  /// scratches start runs with that environment, git's repo variables left
  /// out and its prompts turned off.
  ///
  /// Returns [Refused] where muster takes no claim on the system, the manifests
  /// refuse the load, the working directory cannot be read or no cache is
  /// named, before any process starts or any file is written, and [Loaded]
  /// otherwise, every failure a codebase meets carried as its outcome. Nothing
  /// throws but a bug.
  static Future<Load> load({List<String> manifests = const [], String? root}) =>
      const ProcessLoads().load(named: manifests, root: root);

  /// A new scratch of the codebase [name]: a worktree of its clone at its
  /// pin, in a temporary directory of its own, the consumer's to move to
  /// any commit while every checkout stays at its pin, until it is disposed
  /// of. The clone is cloned where the cache has none and fetched where it
  /// lacks the pin, so a scratch is made whatever the codebase's checkout
  /// gave. [lock] chooses what its package resolves on: each commit's own,
  /// its package handed out unresolved, or the lock its checkout resolves
  /// on, its package handed out resolved on that lock at the pin.
  ///
  /// Another load or scratch acting on the clone is waited on, never acted
  /// beside.
  ///
  /// Returns [Scratched], [NotNamed] where no codebase of the load bears
  /// [name], [NotGit] where a hosted one does, and [ScratchFailed] where
  /// the scratch cannot be made, or, made on its checkout's lock, does not
  /// resolve on it, its directory removed, or left in the temporary
  /// directory where that removal fails too. Nothing throws but a bug.
  Future<ScratchOutcome> scratch(
    CodebaseName name, {
    ScratchLock lock = .afresh,
  }) async {
    final ManifestEntry entry;
    switch (_codebases[name]) {
      case final ManifestEntry found:
        entry = found;
      case null:
        return NotNamed(name);
    }
    final GitCodebase codebase;
    switch (entry.codebase) {
      case Git(codebase: final GitCodebase git):
        codebase = git;
      case Hosted():
        return NotGit(name);
    }
    try {
      final ScratchPath at = await _scratches.make(codebase);
      return Scratched(
        scratchOf(
          _scratches,
          codebase,
          at,
          await _seeded(at, codebase, .beside(entry.manifest), lock),
        ),
      );
    } on StoreFault catch (fault) {
      return ScratchFailed(fault.failure);
    }
  }

  /// The seed of each move of the scratch at [at], of [codebase], as [lock]
  /// chooses it, its package resolved at its pin on its checkout's lock,
  /// read from [locks] where it is kept, where [lock] is
  /// [ScratchLock.checkout]. A scratch whose resolve fails is removed.
  ///
  /// Throws the resolve's [StoreFault].
  Future<MoveSeed> _seeded(
    ScratchPath at,
    GitCodebase codebase,
    LocksDirectory locks,
    ScratchLock lock,
  ) async {
    switch (lock) {
      case .afresh:
        return const CommitSeed();
      case .checkout:
        try {
          return CheckoutSeed(
            await _scratches.resolveAtPin(at, codebase, locks),
          );
        } on StoreFault {
          try {
            await _scratches.remove(at, codebase);
          } on StoreFault {
            // The resolve's own failure is the one its caller acts on. A
            // directory the removal leaves is one the system's sweep of its
            // temporary directory takes.
          }
          rethrow;
        }
    }
  }
}

/// The muster that makes a scratch of each git codebase of [codebases], by
/// its name, through [scratches], its kept locks beside the manifest that
/// names it.
Muster musterOf(
  Map<CodebaseName, ManifestEntry> codebases,
  Scratches scratches,
) => ._(codebases, scratches);
