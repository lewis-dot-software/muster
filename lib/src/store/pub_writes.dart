import '../model/claim_path.dart';
import '../model/environment.dart';
import '../model/fetch_outcome.dart';
import '../model/pub_cache_directory.dart';
import 'claims.dart';
import 'store_fault.dart';

/// What runs each act that may write pub's cache: a resolve or an unpack,
/// one at a time across the isolates of a process and across processes, so
/// none downloads a package while another reads its hash or deletes it.
///
/// Pub takes no lock on its cache. A resolve that reads a hash file another
/// is rewriting finds it wrong, deletes the package and downloads it again,
/// and a reader meanwhile meets a package with files missing.
sealed class PubWrites {
  const PubWrites();

  /// The writes to the cache [environment] names, held under its claim in
  /// [claims], or [UnclaimedPubWrites] where it names none.
  static PubWrites of(Environment environment, Claims claims) =>
      switch (PubCacheDirectory.of(environment)) {
        final PubCacheDirectory cache => ClaimedPubWrites(
          claims,
          .ofPubCache(cache),
        ),
        null => const UnclaimedPubWrites(),
      };

  /// [act] run as a write to the cache, and what it gave.
  ///
  /// Throws what [act] throws, and a [StoreFault] of [StoreFailed] where the
  /// claim's file cannot be made, opened or locked.
  Future<T> holding<T>(Future<T> Function() act);
}

/// Writes to a cache, each holding its claim.
final class ClaimedPubWrites extends PubWrites {
  /// The writes held under [_claim] in [_claims].
  const ClaimedPubWrites(this._claims, this._claim);

  final Claims _claims;

  final ClaimPath _claim;

  @override
  Future<T> holding<T>(Future<T> Function() act) =>
      _claims.holding(_claim, act);
}

/// Writes where the environment names no cache, so pub has none to write,
/// each run with no claim.
final class UnclaimedPubWrites extends PubWrites {
  /// The writes with no claim.
  const UnclaimedPubWrites();

  @override
  Future<T> holding<T>(Future<T> Function() act) => act();
}
