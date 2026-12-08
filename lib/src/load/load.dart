import '../model/codebase_name.dart';
import '../model/fetch_outcome.dart';
import '../model/load_refusal.dart';
import '../model/manifest_entry.dart';
import 'muster.dart';

/// What a load gave: every codebase its manifests name, each with its
/// outcome, or why it refused before any fetch.
sealed class Load {
  const Load();
}

/// A load whose manifests were read, every codebase they name given its
/// outcome.
final class Loaded extends Load {
  /// The load that read [codebases] and gave [outcomes], and makes scratches
  /// of its codebases through [muster].
  const Loaded(this.muster, this.codebases, this.outcomes);

  /// The muster that makes a scratch of each git codebase the manifests name
  /// and opens its history.
  final Muster muster;

  /// Each codebase's entry, as its manifest names it, keyed by its name, in
  /// the manifests' order, each manifest's codebases in its own.
  final Map<CodebaseName, ManifestEntry> codebases;

  /// Each codebase's outcome, keyed by its name, in the manifests' order,
  /// each manifest's codebases in its own.
  final Map<CodebaseName, FetchOutcome> outcomes;
}

/// A load refused before any fetch.
final class Refused extends Load {
  /// The load refused for [reason].
  const Refused(this.reason);

  /// Why the load refused.
  final LoadRefusal reason;
}
