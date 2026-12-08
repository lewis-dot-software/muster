import '../model/codebase_name.dart';
import '../model/fetch_outcome.dart';
import 'history.dart';

/// What an opening of a codebase's history gave: the history, or why it
/// could not be opened.
sealed class HistoryOutcome {
  const HistoryOutcome();
}

/// A history opened, its clone holding the codebase's pin.
final class HistoryOpened extends HistoryOutcome {
  /// The opening that gave [history].
  const HistoryOpened(this.history);

  /// The codebase's history.
  final History history;
}

/// A name no codebase of the load's manifests bears, so it has no history.
final class HistoryNotNamed extends HistoryOutcome {
  /// The opening refused for [name].
  const HistoryNotNamed(this.name);

  /// The name asked for.
  final CodebaseName name;
}

/// A codebase the load's manifests name that is not a git codebase, a hosted
/// one, so it has no history to read.
final class HistoryNotGit extends HistoryOutcome {
  /// The opening refused for [name].
  const HistoryNotGit(this.name);

  /// The name asked for.
  final CodebaseName name;
}

/// An opening that failed, its clone not brought to the codebase's pin.
final class HistoryFailed extends HistoryOutcome {
  /// The opening that failed for [failure].
  const HistoryFailed(this.failure);

  /// Why the clone could not be brought to the pin.
  final ActFailure failure;
}
