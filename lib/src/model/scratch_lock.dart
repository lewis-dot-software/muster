/// The lock a scratch's package resolves on, chosen as the scratch is made.
enum ScratchLock {
  /// Each commit's own: the scratch is handed out unresolved at its pin, and
  /// each move resolves its package afresh, seeded by the `pubspec.lock` the
  /// commit holds, or by none where its codebase sets its commit's lock
  /// aside.
  afresh,

  /// The lock its codebase's checkout resolves on: the scratch is handed out
  /// resolved on that lock at its pin, and each move resolves its package
  /// seeded by it, so a hosted package stands at its version wherever the
  /// commit's constraints allow it.
  checkout,
}
