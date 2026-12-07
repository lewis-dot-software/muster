import 'fetch_outcome.dart';

/// What a scratch's move to a commit gave: the scratch at the commit,
/// resolved, or why it could not be moved there or resolved there.
sealed class Move {
  const Move();
}

/// A scratch at the commit it was moved to, holding that commit's tracked
/// files, its package resolved afresh by its codebase's toolchain.
final class Moved extends Move {
  /// The move that brought the scratch to its commit and resolved it.
  const Moved();
}

/// A scratch at the commit it was moved to, holding that commit's tracked
/// files alone, with no `pubspec.yaml` at its codebase's root to resolve.
final class NoPackage extends Move {
  /// The move that brought the scratch to a commit with no package at its
  /// root.
  const NoPackage();
}

/// A scratch at the commit it was moved to, whose package did not resolve
/// there.
final class Unresolved extends Move {
  /// The move whose resolve failed for [failure].
  const Unresolved(this.failure);

  /// Why the package did not resolve.
  final ActFailure failure;
}

/// A move that failed, the scratch left wherever the failure left it.
final class MoveFailed extends Move {
  /// The move that failed for [failure].
  const MoveFailed(this.failure);

  /// Why the scratch could not be moved.
  final ActFailure failure;
}
