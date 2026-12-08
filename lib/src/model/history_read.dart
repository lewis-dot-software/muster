import 'fetch_outcome.dart';

/// What a read of a git codebase's history gave: its [Read.value], or why
/// git could not give it.
sealed class HistoryRead<T> {
  const HistoryRead();
}

/// A read that gave [value].
final class Read<T> extends HistoryRead<T> {
  /// The read that gave [value].
  const Read(this.value);

  /// What the history holds of what was asked.
  final T value;
}

/// A read that failed, git failing or writing what muster could not read.
final class ReadFailed<T> extends HistoryRead<T> {
  /// The read that failed for [failure].
  const ReadFailed(this.failure);

  /// Why git could not give the read.
  final ActFailure failure;
}
