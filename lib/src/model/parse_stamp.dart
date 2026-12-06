import 'dart:convert';

import 'codebase_name.dart';
import 'commit.dart';
import 'content_hash.dart';
import 'git_lock.dart';
import 'git_url.dart';
import 'hosted_example.dart';
import 'lock_source.dart';
import 'package.dart';
import 'package_name.dart';
import 'package_version.dart';
import 'repo_root.dart';
import 'resolution.dart';
import 'sdk_version.dart';
import 'stamp.dart';
import 'stamped_codebase.dart';
import 'stamped_package.dart';
import 'toolchain.dart';

/// The stamp [text] holds, a JSON object of a stamp's values, or null where it
/// holds none: text that is no JSON object of exactly the keys of a stamp of
/// one kind, a value its key cannot take, the other kind's value set,
/// packages that leave out the root, or a hosted example both unresolved and
/// stamped.
Stamp? parseStamp(String text) {
  final Object? json;
  try {
    json = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (json
      case {
        'sdk': final String sdk,
        'packages': final Map<String, Object?> packages,
      }
      when json.length == _stampKeys) {
    if (_packages(packages) case (
      :final StampedPackage root,
      :final StampedPackage? example,
    )) {
      if ((_kind(json, example), SdkVersion.parse(sdk)) case (
        final StampedCodebase kind,
        final SdkVersion sdk,
      )) {
        return (kind: kind, root: root, sdk: sdk);
      }
    }
  }
  return null;
}

/// How many keys a stamp's object holds, of either kind.
const int _stampKeys = 10;

/// The example a hosted stamp's `unresolved` [json] and its [stamped]
/// example package name together, or null where [json] is neither null nor
/// an object of exactly its two keys holding a package's name, or names a
/// path dependency beside a stamped example.
HostedExample? _hostedExample(Object? json, StampedPackage? stamped) =>
    switch ((json, stamped)) {
      (null, null) => const NoHostedExample(),
      (null, final StampedPackage stamped) => HostedExampleResolved(stamped),
      ({'dependency': final String dependency, 'path': final String path}, null)
          when json is Map && json.length == 2 =>
        switch (PackageName.parse(dependency)) {
          final PackageName dependency => HostedExampleUnresolved((
            dependency: dependency,
            path: path,
          )),
          null => null,
        },
      _ => null,
    };

/// The hash of the tracked files' edits a stamp's [json] names, or null
/// where [json] is neither null nor a hash.
_Edits? _edits(Object? json) => switch (json) {
  null => (null,),
  final String hex => switch (ContentHash.parse(hex)) {
    final ContentHash hash => (hash,),
    null => null,
  },
  _ => null,
};

/// A stamp's tracked files' edits: the hash of them, null where the stamp
/// names none.
typedef _Edits = (ContentHash? edits,);

/// A stamp's packages: what it records of the [root]'s resolve, and of the
/// [example]'s, null where it records none.
typedef _Packages = ({StampedPackage root, StampedPackage? example});

/// How many keys a stamped package's object holds.
const int _packageKeys = 3;

final Map<String, Package> _packageNames = Package.values.asNameMap();
final Map<String, LockSource> _sources = LockSource.values.asNameMap();

/// The codebase a stamp's object [json] names, by the keys of its kind, with
/// what a resolve of that kind leaves, its [example] package stamped among
/// it, or null where it names none: a git codebase's edits beside no
/// unresolved example, or a hosted codebase's example beside no edits and no
/// lock.
StampedCodebase? _kind(Map<Object?, Object?> json, StampedPackage? example) =>
    switch (json) {
      {
        'name': final String name,
        'git': final String git,
        'commit': final String commit,
        'root': final String root,
        'lock': final String lock,
        'toolchain': final String toolchain,
        'edits': final Object? edits,
        'unresolved': null,
      } =>
        switch ((
          CodebaseName.parse(name),
          GitUrl.parse(git),
          Commit.parse(commit),
          RepoRoot.parse(root),
          GitLock.parse(lock),
          Toolchain.parse(toolchain),
          _edits(edits),
        )) {
          (
            final CodebaseName name,
            final GitUrl url,
            final Commit commit,
            final RepoRoot root,
            final GitLock lock,
            final Toolchain toolchain,
            (final ContentHash? edits,),
          ) =>
            StampedGit(
              (
                name: name,
                url: url,
                commit: commit,
                root: root,
                lock: lock,
                toolchain: toolchain,
              ),
              edits: edits,
              example: example,
            ),
          _ => null,
        },
      {
        'name': final String name,
        'hosted': final String package,
        'version': final String version,
        'resolution': final String resolution,
        'lock': null,
        'toolchain': final String toolchain,
        'unresolved': final Object? unresolved,
        'edits': null,
      } =>
        switch ((
          CodebaseName.parse(name),
          PackageName.parse(package),
          PackageVersion.parse(version),
          Resolution.parse(resolution),
          Toolchain.parse(toolchain),
          _hostedExample(unresolved, example),
        )) {
          (
            final CodebaseName name,
            final PackageName package,
            final PackageVersion version,
            final Resolution resolution,
            final Toolchain toolchain,
            final HostedExample example,
          ) =>
            StampedHosted((
              name: name,
              package: package,
              version: version,
              resolution: resolution,
              toolchain: toolchain,
            ), example: example),
          _ => null,
        },
      _ => null,
    };

/// The packages a stamp's [json] names, or null where it names a package
/// muster does not know, a value its package cannot take, or no root.
_Packages? _packages(Map<String, Object?> json) {
  final Map<Package, StampedPackage> packages = {};
  for (final MapEntry<String, Object?>(:key, :value) in json.entries) {
    final Package? package = _packageNames[key];
    if (package == null) {
      return null;
    }
    if (value
        case {
          'source': final String source,
          'lock': final String lock,
          'packageConfig': final String packageConfig,
        }
        when value.length == _packageKeys) {
      if ((
            _sources[source],
            ContentHash.parse(lock),
            ContentHash.parse(packageConfig),
          )
          case (
            final LockSource source,
            final ContentHash lock,
            final ContentHash packageConfig,
          )) {
        packages[package] = (
          source: source,
          lock: lock,
          packageConfig: packageConfig,
        );
        continue;
      }
    }
    return null;
  }
  return switch (packages[Package.root]) {
    final StampedPackage root => (
      root: root,
      example: packages[Package.example],
    ),
    null => null,
  };
}
