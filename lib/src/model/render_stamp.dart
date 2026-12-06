import 'dart:convert';

import 'content_hash.dart';
import 'git_codebase.dart';
import 'hosted_codebase.dart';
import 'hosted_example.dart';
import 'package.dart';
import 'package_name.dart';
import 'stamp.dart';
import 'stamped_codebase.dart';
import 'stamped_package.dart';
import 'stamped_package_of.dart';

/// The text of [stamp], a JSON object of its values, its codebase's as its
/// kind writes them, its packages in [Package]'s order, its unresolved
/// example's path dependency, the hash of its tracked files' edits and a git
/// codebase's lock, each null where there is none, the other kind's always.
String renderStamp(Stamp stamp) {
  final (
    Map<String, Object?> codebase,
    Map<String, Object?> left,
  ) = switch (stamp.kind) {
    StampedGit(:final GitCodebase git, :final ContentHash? edits) => (
      {
        'name': git.name.name,
        'git': git.url.url,
        'commit': git.commit.hash,
        'root': git.root.path,
        'lock': git.lock.word,
        'toolchain': git.toolchain.name,
      },
      {'unresolved': null, 'edits': edits?.hex},
    ),
    StampedHosted(:final HostedCodebase hosted, :final HostedExample example) =>
      (
        {
          'name': hosted.name.name,
          'hosted': hosted.package.name,
          'version': hosted.version.version,
          'resolution': hosted.resolution.word,
          'lock': null,
          'toolchain': hosted.toolchain.name,
        },
        {
          'unresolved': switch (example) {
            HostedExampleUnresolved(
              outside: (:final PackageName dependency, :final String path),
            ) =>
              {'dependency': dependency.name, 'path': path},
            NoHostedExample() || HostedExampleResolved() => null,
          },
          'edits': null,
        },
      ),
  };
  final Map<String, Object?> packages = {
    for (final Package package in Package.values)
      if (stampedPackageOf(stamp, package) case final StampedPackage stamped)
        package.name: {
          'source': stamped.source.name,
          'lock': stamped.lock.hex,
          'packageConfig': stamped.packageConfig.hex,
        },
  };
  final String json = const JsonEncoder.withIndent('  ').convert({
    ...codebase,
    'sdk': stamp.sdk.version,
    'packages': packages,
    ...left,
  });
  return '$json\n';
}
