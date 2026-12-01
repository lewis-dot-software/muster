import 'package:grit/grit.dart';
import 'package:muster/src/model/codebase.dart';
import 'package:muster/src/model/content_hash.dart';
import 'package:muster/src/model/git_codebase.dart';
import 'package:muster/src/model/hosted_codebase.dart';
import 'package:muster/src/model/hosted_example.dart';
import 'package:muster/src/model/lock_source.dart';
import 'package:muster/src/model/outside_path.dart';
import 'package:muster/src/model/package.dart';
import 'package:muster/src/model/sdk_version.dart';
import 'package:muster/src/model/stamp.dart';
import 'package:muster/src/model/stamped_codebase.dart';
import 'package:muster/src/model/stamped_package.dart';
import 'package:test/test.dart';

import 'manifests.dart';

/// The stamp of the codebase [kind] records, its [root] package resolved by
/// [sdk].
Stamp stampOf(StampedCodebase kind, StampedPackage root, SdkVersion sdk) =>
    (kind: kind, root: root, sdk: sdk);

/// Matches a stamp whose every value is [stamp]'s.
Matcher sameStamp(Stamp stamp) => isA<Stamp>()
    .having((Stamp s) => s.kind, 'kind', stamp.kind)
    .having((Stamp s) => s.root, 'root', stamp.root)
    .having((Stamp s) => s.sdk, 'sdk', stamp.sdk);

/// A file's hash.
final Gen<ContentHash> anyContentHash = hexOfLength(64)
    .map((String hex) => .parse(hex)!);

/// The hash of a git checkout's tracked files' edits, or null for none.
final Gen<ContentHash?> anyEdits = .oneOf([
  .element([null]),
  anyContentHash,
]);

/// An SDK's version.
final Gen<SdkVersion> anySdkVersion = .build(
  (Draw draw) => .parse(
    '${draw(.integer(min: 0, max: 19))}.${draw(.integer(min: 0, max: 19))}.0'
    '${draw(.element(['', '-0.1.pre', '+hotfix.1']))}',
  )!,
);

/// What a stamp records of one package.
final Gen<StampedPackage> anyStampedPackage = .build(
  (Draw draw) => (
    source: draw(.element(LockSource.values)),
    lock: draw(anyContentHash),
    packageConfig: draw(anyContentHash),
  ),
);

/// A path dependency that leaves its package, its path any text, line
/// breaks and quotes among it.
final Gen<OutsidePath> anyOutsidePath = .build((Draw draw) {
  final String dependency = draw(.element(['b', 'freezed_annotation', 'a.b']));
  final String odd = draw(.element(['', '\n', '\t', '"', r'\', '\u2028']));
  return (dependency: .parse(dependency)!, path: '../../$dependency$odd');
});

/// A stamp's packages, the root's always among them and the example's
/// drawn or not.
final Gen<Map<Package, StampedPackage>> anyStampedPackages = .build(
  (Draw draw) => {
    .root: draw(anyStampedPackage),
    if (draw(.boolean())) .example: draw(anyStampedPackage),
  },
);

/// A git stamp's example: none, or the package it stamps.
final Gen<StampedPackage?> anyGitExample = .oneOf([
  .element([null]),
  anyStampedPackage,
]);

/// A hosted stamp's example: none, resolved or left unresolved.
final Gen<HostedExample> anyHostedExample = .oneOf([
  .element([const NoHostedExample()]),
  anyStampedPackage.map(HostedExampleResolved.new),
  anyOutsidePath.map(HostedExampleUnresolved.new),
]);

/// A stamp of any codebase, of either kind, a hosted one's example none,
/// resolved or left unresolved, and a git one's resolve leaving edits or not
/// and its example stamped or not.
final Gen<Stamp> anyStamp = .build((Draw draw) {
  final Codebase codebase = draw(anyCodebase());
  return stampOf(
    switch (codebase) {
      Git(codebase: final GitCodebase git) => StampedGit(
        git,
        edits: draw(anyEdits),
        example: draw(anyGitExample),
      ),
      Hosted(codebase: final HostedCodebase hosted) => StampedHosted(
        hosted,
        example: draw(anyHostedExample),
      ),
    },
    draw(anyStampedPackage),
    draw(anySdkVersion),
  );
});
