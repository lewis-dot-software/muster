import 'fetch_outcome.dart';

/// What a scratch's move to a commit gave: the scratch at the commit,
/// resolved, or why it could not be moved there or resolved there.
sealed class Move {
  const Move();
}

/// A scratch at the commit it was moved to, holding that commit's tracked
/// files, its package resolved by its codebase's toolchain.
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
/// there, its toolchain failing on the commit's own packages.
final class Unresolved extends Move {
  /// The move whose resolve failed for [failure].
  const Unresolved(this.failure);

  /// The toolchain's failure to resolve the package.
  final CommandFailed failure;
}

/// A scratch at the commit it was moved to, whose package's resolve a host
/// failed: pub.dev or a git host did not answer, dropped the connection,
/// answered with what pub could not read, answered with its own failure,
/// a timeout, a rate limit or a server's error, or served a package archive
/// pub would not take, whose bytes its hash or checksum does not name or
/// that will not extract. It says nothing of the commit.
final class HostFailed extends Move {
  /// The move whose resolve failed for [failure], whose standard error says
  /// in [line] that a host failed it.
  const HostFailed(this.failure, this.line);

  /// The toolchain's failure to resolve the package.
  final CommandFailed failure;

  /// The first line of the toolchain's standard error that says a host
  /// failed it, trimmed.
  final String line;
}

/// A move that failed for what says nothing of the commit: the scratch could
/// not be moved to it, or its package's resolve could not run, the scratch
/// left wherever the failure left it.
final class MoveFailed extends Move {
  /// The move that failed for [failure].
  const MoveFailed(this.failure);

  /// Why the scratch could not be moved or its resolve could not run.
  final ActFailure failure;
}
