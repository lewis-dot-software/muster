import 'hosted_example.dart';
import 'package.dart';
import 'stamp.dart';
import 'stamped_codebase.dart';
import 'stamped_package.dart';

/// What [stamp] records of its [package]'s resolve, null for an example it
/// stamps none of.
StampedPackage? stampedPackageOf(Stamp stamp, Package package) =>
    switch ((package, stamp.kind)) {
      (.root, _) => stamp.root,
      (.example, StampedGit(:final StampedPackage? example)) => example,
      (
        .example,
        StampedHosted(
          example: HostedExampleResolved(:final StampedPackage package),
        ),
      ) =>
        package,
      (
        .example,
        StampedHosted(example: NoHostedExample() || HostedExampleUnresolved()),
      ) =>
        null,
    };
