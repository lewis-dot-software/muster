import 'package:muster/muster.dart';
import 'package:muster/src/load/loads.dart';
import 'package:muster/src/load/locking.dart';
import 'package:muster/src/load/muster.dart';
import 'package:muster/src/store/cache.dart';
import 'package:muster/src/store/claims.dart';
import 'package:muster/src/store/pub_writes.dart';
import 'package:muster/src/store/runner.dart';

import 'host.dart';
import 'locker.dart';

/// Runs that give what they were made with, starting no process and
/// touching no file, keeping the manifests each was named.
class FixedLoads implements Loads {
  /// The runs whose every load gives [loads] and every lock [locks].
  FixedLoads({Load? loads, Locking? locks})
    : _loads = loads ?? Loaded(_muster, const {}, const {}),
      _locks = locks ?? const Locked({}, []);

  /// The runs whose every load gives [outcomes], beside no codebase's entry.
  FixedLoads.loading(Map<CodebaseName, FetchOutcome> outcomes)
    : this(loads: Loaded(_muster, const {}, outcomes));

  final Load _loads;

  final Locking _locks;

  /// The manifests each run was named, in order.
  final List<List<String>> named = [];

  @override
  Future<Load> load({List<String> named = const [], String? root}) async {
    this.named.add(named);
    return _loads;
  }

  @override
  Future<Locking> lock({List<String> named = const []}) async {
    this.named.add(named);
    return _locks;
  }
}

/// A muster of no codebase, whose scratches nothing makes and whose
/// histories nothing opens.
final Muster _muster = musterOf(
  const {},
  .new(
    _cache,
    _none,
    _claims,
    const UnclaimedPubWrites(),
    .new('/temp', .posix),
  ),
  .new(_cache, _none, _claims),
);

final Cache _cache = .new(
  .of((variables: {'MUSTER_CACHE': '/cache'}, os: .posix))!,
  _none,
  _claims,
);

final Runner _none = .new(const {}, host);

final Claims _claims = .new(testLocker);
