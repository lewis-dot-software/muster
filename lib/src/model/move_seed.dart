/// What seeds the resolve of a scratch's package after each move.
sealed class MoveSeed {
  const MoveSeed();
}

/// The `pubspec.lock` the commit holds, or none where the codebase sets its
/// commit's lock aside.
final class CommitSeed extends MoveSeed {
  /// The seed of each commit's own lock.
  const CommitSeed();
}

/// The lock the codebase's checkout resolves on, read as the scratch was
/// made.
final class CheckoutSeed extends MoveSeed {
  /// The seed of the lock whose bytes are [lock].
  const CheckoutSeed(this.lock);

  /// The lock's bytes.
  final List<int> lock;
}
