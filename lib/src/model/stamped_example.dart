import 'example.dart';
import 'outside_path.dart';
import 'package.dart';
import 'package_path.dart';
import 'stamp.dart';
import 'stamped_codebase.dart';

/// What [stamp] records of its checkout's example, whose package is at
/// [example]: left unresolved where a hosted stamp names why, resolved where
/// the stamp names its package, and else none.
Example stampedExample(Stamp stamp, PackagePath example) => switch ((
  stamp.kind,
  stamp.packages.containsKey(Package.example),
)) {
  (StampedHosted(unresolved: final OutsidePath outside), _) =>
    ExampleUnresolved(outside),
  (StampedHosted(unresolved: null) || StampedGit(), true) => ExampleResolved(
    example,
  ),
  (StampedHosted(unresolved: null) || StampedGit(), false) => const NoExample(),
};
