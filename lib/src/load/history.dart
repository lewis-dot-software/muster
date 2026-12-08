import '../model/clone_path.dart';
import '../model/commit.dart';
import '../model/git_codebase.dart';
import '../model/history_read.dart';
import '../model/repo_path.dart';
import '../store/histories.dart';
import '../store/store_fault.dart';

/// The history of a git codebase, read from its clone, whose whole history
/// every commit of its pin's reaches, so a consumer runs no git of its own.
final class History {
  History._(this._histories, this._codebase, this._clone);

  final Histories _histories;

  final GitCodebase _codebase;

  final ClonePath _clone;

  /// The codebase's pin and each commit it descends from, the pin first and
  /// none before a commit that descends from it, the first [count] alone
  /// where it is given.
  ///
  /// Returns [Read] with them, or [ReadFailed] with why. Nothing throws but
  /// a bug, a negative [count] among them.
  Future<HistoryRead<List<Commit>>> commits({int? count}) => _read(
    () => _histories.commits(_clone, _codebase.commit, count: _counted(count)),
  );

  /// Of [commits], the ones that touch any of [paths], each a path from the
  /// repo's top naming itself and every path under it, as `git log` of the
  /// paths lists them: a commit whose files under them differ from its
  /// parent's, a merge whose differ from every parent's, and past a merge
  /// that matches a parent there, that parent's line alone, the first
  /// [count] alone where it is given. Where [paths] is empty, none, with no
  /// process started.
  ///
  /// Returns [Read] with them, or [ReadFailed] with why. Nothing throws but
  /// a bug, a negative [count] among them.
  Future<HistoryRead<List<Commit>>> touching(
    Set<RepoPath> paths, {
    int? count,
  }) async {
    final int? counted = _counted(count);
    if (paths.isEmpty) {
      return const Read([]);
    }
    return _read(
      () => _histories.commits(
        _clone,
        _codebase.commit,
        touching: paths,
        count: counted,
      ),
    );
  }

  /// The parents of [commit], any commit the codebase's clone holds, in
  /// order: none for a root commit, and a merge's first parent first.
  ///
  /// Returns [Read] with them, or [ReadFailed] with why, a commit the clone
  /// lacks among it. Nothing throws but a bug.
  Future<HistoryRead<List<Commit>>> parents(Commit commit) =>
      _read(() => _histories.parents(_clone, commit));

  /// Every path from the repo's top whose file differs between the trees of
  /// [before] and [after], any commits the codebase's clone holds: one
  /// added, removed, or changed in mode or contents, and a renamed one as
  /// both its paths.
  ///
  /// Returns [Read] with them, or [ReadFailed] with why, a commit the clone
  /// lacks among it. Nothing throws but a bug.
  Future<HistoryRead<Set<RepoPath>>> changed(Commit before, Commit after) =>
      _read(() => _histories.changed(_clone, before, after));
}

/// [count], or a [RangeError] thrown where it is negative.
int? _counted(int? count) =>
    count == null ? null : RangeError.checkNotNegative(count, 'count');

/// What [read] gives, as [Read], or its fault as [ReadFailed].
Future<HistoryRead<T>> _read<T>(Future<T> Function() read) async {
  try {
    return Read(await read());
  } on StoreFault catch (fault) {
    return ReadFailed(fault.act);
  }
}

/// The history of [codebase], read from its clone at [clone] through
/// [histories].
History historyOf(Histories histories, GitCodebase codebase, ClonePath clone) =>
    ._(histories, codebase, clone);
