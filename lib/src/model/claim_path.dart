import 'checkout_path.dart';
import 'clone_path.dart';
import 'pub_cache_directory.dart';

/// The file a claim on one clone or one checkout is held on, beside what it
/// claims, or the claim on pub's cache, inside it.
extension type const ClaimPath._(String path) {
  /// The claim on [checkout], its directory's name with `.claim` after it.
  static ClaimPath ofCheckout(CheckoutPath checkout) =>
      ._('${checkout.path}.claim');

  /// The claim on [clone], its directory's name with `.claim` after it.
  static ClaimPath ofClone(ClonePath clone) => ._('${clone.path}.claim');

  /// The claim on [cache], `muster.claim` inside it, where it moves with
  /// the cache and goes with pub's own clean of it.
  static ClaimPath ofPubCache(PubCacheDirectory cache) =>
      ._(cache.os.paths.join(cache.path, 'muster.claim'));
}
