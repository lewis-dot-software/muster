import 'fetch_outcome.dart';
import 'load_refusal.dart';

/// What a consumer's act run holding the claim on pub's cache gave.
sealed class PubCacheHolding<T> {
  const PubCacheHolding();
}

/// The act ran, holding the claim where the environment names a cache, and
/// gave [result].
final class Held<T> extends PubCacheHolding<T> {
  /// The act's run, which gave [result].
  const Held(this.result);

  /// What the act gave.
  final T result;
}

/// The act did not run, since muster takes no claim on the system, for
/// [refusal].
final class Unclaimable<T> extends PubCacheHolding<T> {
  /// The act unrun for [refusal].
  const Unclaimable(this.refusal);

  /// Why muster takes no claim on the system.
  final NoClaim refusal;
}

/// The act did not run, since the claim's file could not be made, opened or
/// locked, for [failure].
final class HoldFailed<T> extends PubCacheHolding<T> {
  /// The act unrun for [failure].
  const HoldFailed(this.failure);

  /// The file act that failed.
  final StoreFailed failure;
}
