import '../model/codebase_name.dart';
import '../model/fetch_outcome.dart';
import 'scratch.dart';

/// What a scratch's make gave: the scratch, or why it could not be made.
sealed class ScratchOutcome {
  const ScratchOutcome();
}

/// A scratch made, at its codebase's pin.
final class Scratched extends ScratchOutcome {
  /// The make that gave [scratch].
  const Scratched(this.scratch);

  /// The scratch, the consumer's own to move until it is disposed of.
  final Scratch scratch;
}

/// A name no codebase of the load's manifests bears, so no scratch of it can
/// be made.
final class NotNamed extends ScratchOutcome {
  /// The make refused for [name].
  const NotNamed(this.name);

  /// The name asked for.
  final CodebaseName name;
}

/// A codebase the load's manifests name that is not a git codebase, a hosted
/// one, so it has no commits for a scratch to move between.
final class NotGit extends ScratchOutcome {
  /// The make refused for [name].
  const NotGit(this.name);

  /// The name asked for.
  final CodebaseName name;
}

/// A make that failed, or, on its checkout's lock, did not resolve, its
/// directory removed, or left in the temporary directory where that removal
/// fails too.
final class ScratchFailed extends ScratchOutcome {
  /// The make that failed for [failure].
  const ScratchFailed(this.failure);

  /// Why the scratch could not be made: an [ActFailure], or [Unlocked] where
  /// it is made on its checkout's lock and that lock is a kept one not
  /// there.
  final FetchFailure failure;
}
