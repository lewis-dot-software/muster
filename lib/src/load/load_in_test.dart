import 'package:test/test.dart';

import '../model/codebase_name.dart';
import '../model/disposal.dart';
import '../model/fetch_outcome.dart';
import '../model/package_path.dart';
import '../model/scratch_lock.dart';
import 'load.dart';
import 'muster.dart';
import 'scratch.dart';
import 'scratch_outcome.dart';

/// A load as a test takes from it: a codebase's package, or a scratch of
/// one disposed of when the test ends, the test failing, with a line saying
/// why, on every other outcome.
extension LoadInTest on Load {
  /// The package the load fetched the codebase [name] to, at its pin,
  /// resolved.
  ///
  /// Fails the test where the load refused, naming its refusal, where no
  /// codebase of the load bears [name], and where the codebase was not
  /// fetched, naming its [FetchFailure].
  PackagePath fetchedPackage(CodebaseName name) => switch (this) {
    Refused(:final reason) => fail('The load refused: $reason'),
    Loaded(:final outcomes) => switch (outcomes[name]) {
      Fetched(:final PackagePath package) => package,
      final FetchFailure failure => fail('${name.name}: $failure'),
      null => fail('${name.name}: no codebase of the load bears it'),
    },
  };

  /// A new scratch of the codebase [name], made on what [lock] chooses, as
  /// [Muster.scratch] makes one, and disposed of when the test that calls
  /// it ends, from inside a test alone.
  ///
  /// Fails the test where the load refused, naming its refusal, where no
  /// codebase of the load bears [name], where a hosted one does, and where
  /// the scratch was not made, naming its [FetchFailure]. Fails the test as
  /// it ends where the scratch was not disposed of, naming its
  /// [ActFailure].
  Future<Scratch> scratched(
    CodebaseName name, {
    ScratchLock lock = .afresh,
  }) async {
    final Scratch scratch = switch (this) {
      Refused(:final reason) => fail('The load refused: $reason'),
      Loaded(:final muster) => switch (await muster.scratch(name, lock: lock)) {
        Scratched(:final Scratch scratch) => scratch,
        NotNamed() => fail('${name.name}: no codebase of the load bears it'),
        NotGit() => fail(
          '${name.name}: a hosted codebase, with no commits to scratch',
        ),
        ScratchFailed(:final FetchFailure failure) => fail(
          '${name.name}: no scratch was made: $failure',
        ),
      },
    };
    addTearDown(() async {
      switch (await scratch.dispose()) {
        case Disposed():
          break;
        case DisposalFailed(:final ActFailure failure):
          fail('${name.name}: the scratch was not disposed of: $failure');
      }
    });
    return scratch;
  }
}
