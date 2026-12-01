import 'codebase.dart';
import 'content_hash.dart';
import 'git_codebase.dart';
import 'hosted_codebase.dart';
import 'outside_path.dart';

/// What a stamp records of its codebase, by the codebase's kind: the
/// codebase as its manifest names it, beside what a resolve of that kind
/// alone leaves.
sealed class StampedCodebase {
  const StampedCodebase();

  /// The codebase as its manifest names it.
  Codebase get codebase => switch (this) {
    StampedGit(:final GitCodebase git) => Git(git),
    StampedHosted(:final HostedCodebase hosted) => Hosted(hosted),
  };
}

/// What a stamp records of a git codebase.
final class StampedGit extends StampedCodebase {
  /// The git codebase [git], its resolve leaving the tracked files' [edits].
  const StampedGit(this.git, {required this.edits});

  /// The git codebase.
  final GitCodebase git;

  /// The hash of the tracked files' edits the resolve left, as the
  /// checkout's worktree reads them, null where it left none.
  final ContentHash? edits;

  @override
  bool operator ==(Object other) =>
      other is StampedGit && other.git == git && other.edits == edits;

  @override
  int get hashCode => Object.hash(StampedGit, git, edits);

  @override
  String toString() => 'StampedGit($git, edits: $edits)';
}

/// What a stamp records of a hosted codebase.
final class StampedHosted extends StampedCodebase {
  /// The hosted codebase [hosted], its example left [unresolved] for the
  /// path dependency named, where one is.
  const StampedHosted(this.hosted, {required this.unresolved});

  /// The hosted codebase.
  final HostedCodebase hosted;

  /// The path dependency that left the example unresolved, null where none
  /// did.
  final OutsidePath? unresolved;

  @override
  bool operator ==(Object other) =>
      other is StampedHosted &&
      other.hosted == hosted &&
      other.unresolved == unresolved;

  @override
  int get hashCode => Object.hash(StampedHosted, hosted, unresolved);

  @override
  String toString() => 'StampedHosted($hosted, unresolved: $unresolved)';
}
