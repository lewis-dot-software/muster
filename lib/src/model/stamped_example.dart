import 'example.dart';
import 'hosted_example.dart';
import 'outside_path.dart';
import 'package_path.dart';
import 'stamped_codebase.dart';
import 'stamped_package.dart';

/// What [kind] records of its checkout's example, whose package is at
/// [example]: resolved where it stamps the example's package, left
/// unresolved where a hosted one names why, and else none.
Example stampedExample(
  StampedCodebase kind,
  PackagePath example,
) => switch (kind) {
  StampedGit(example: StampedPackage()) ||
  StampedHosted(example: HostedExampleResolved()) => ExampleResolved(example),
  StampedHosted(example: HostedExampleUnresolved(:final OutsidePath outside)) =>
    ExampleUnresolved(outside),
  StampedGit(example: null) ||
  StampedHosted(example: NoHostedExample()) => const NoExample(),
};
