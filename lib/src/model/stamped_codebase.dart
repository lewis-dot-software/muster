import 'codebase.dart';
import 'content_hash.dart';
import 'git_codebase.dart';
import 'hosted_codebase.dart';
import 'hosted_example.dart';
import 'stamped_package.dart';

/// What a stamp records of its codebase, by the codebase's kind: the
/// codebase as its manifest names it, beside what a resolve of that kind
/// alone leaves, its example's among it.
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
  /// The git codebase [git], its resolve leaving the tracked files' [edits]
  /// and its [example] stamped.
  const StampedGit(this.git, {required this.edits, required this.example});

  /// The git codebase.
  final GitCodebase git;

  /// The hash of the tracked files' edits the resolve left, as the
  /// checkout's worktree reads them, null where it left none.
  final ContentHash? edits;

  /// What the stamp records of the example's resolve, null where the pin
  /// holds no example.
  final StampedPackage? example;

  @override
  bool operator ==(Object other) =>
      other is StampedGit &&
      other.git == git &&
      other.edits == edits &&
      other.example == example;

  @override
  int get hashCode => Object.hash(StampedGit, git, edits, example);

  @override
  String toString() => 'StampedGit($git, edits: $edits, example: $example)';
}

/// What a stamp records of a hosted codebase.
final class StampedHosted extends StampedCodebase {
  /// The hosted codebase [hosted], its [example] none, resolved or left
  /// unresolved.
  const StampedHosted(this.hosted, {required this.example});

  /// The hosted codebase.
  final HostedCodebase hosted;

  /// What the stamp records of the example.
  final HostedExample example;

  @override
  bool operator ==(Object other) =>
      other is StampedHosted &&
      other.hosted == hosted &&
      other.example == example;

  @override
  int get hashCode => Object.hash(StampedHosted, hosted, example);

  @override
  String toString() => 'StampedHosted($hosted, example: $example)';
}
