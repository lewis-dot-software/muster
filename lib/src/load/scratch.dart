import '../model/commit.dart';
import '../model/disposal.dart';
import '../model/git_codebase.dart';
import '../model/move.dart';
import '../model/package_path.dart';
import '../model/scratch_path.dart';
import '../store/scratches.dart';
import '../store/store_fault.dart';

/// A worktree of a codebase's clone in a temporary directory, a consumer's
/// own to move to any commit, since no load reads it, until it is disposed
/// of.
final class Scratch {
  Scratch._(this._scratches, this._codebase, this._at);

  final Scratches _scratches;

  final GitCodebase _codebase;

  final ScratchPath _at;

  /// The package at the codebase's root, inside the scratch.
  PackagePath get package => packageInScratch(_at, _codebase.root);

  /// Moves the scratch to [commit], holding that commit's tracked files
  /// alone: every tracked file's edit reverted and every other file removed,
  /// ignored ones among them, the clone fetched first where it lacks
  /// [commit]. Then resolves [package] afresh by the codebase's toolchain,
  /// its example left unresolved, on the `pubspec.lock` the commit holds as
  /// a start, or on none where the codebase sets its commit's lock aside. No
  /// checkout of any consumer's is touched.
  ///
  /// Returns [Moved], [NoPackage] where the commit holds no `pubspec.yaml`
  /// at the codebase's root, [Unresolved] with why where the package does
  /// not resolve, or [MoveFailed] with why. Nothing throws but a bug.
  Future<Move> move(Commit commit) async {
    try {
      await _scratches.move(_at, _codebase, commit);
    } on StoreFault catch (fault) {
      return MoveFailed(fault.act);
    }
    try {
      return await _scratches.resolve(_at, _codebase)
          ? const Moved()
          : const NoPackage();
    } on StoreFault catch (fault) {
      return Unresolved(fault.act);
    }
  }

  /// Removes the scratch, its directory and its clone's record of it, so
  /// nothing of it is left. A scratch disposed of already is disposed of
  /// again with nothing to remove.
  ///
  /// Returns [Disposed], or [DisposalFailed] with why. Nothing throws but a
  /// bug.
  Future<Disposal> dispose() async {
    try {
      await _scratches.remove(_at, _codebase);
      return const Disposed();
    } on StoreFault catch (fault) {
      return DisposalFailed(fault.act);
    }
  }
}

/// The scratch at [at], of [codebase], moved and removed through
/// [scratches].
Scratch scratchOf(Scratches scratches, GitCodebase codebase, ScratchPath at) =>
    ._(scratches, codebase, at);
