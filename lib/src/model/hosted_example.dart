import 'outside_path.dart';
import 'stamped_package.dart';

/// What a hosted stamp records of its checkout's example: none, resolved
/// with the package it stamps, or left unresolved for its path dependency.
sealed class HostedExample {
  const HostedExample();
}

/// A hosted package that holds no example with a pubspec of its own.
final class NoHostedExample extends HostedExample {
  /// The example of a hosted package that holds none.
  const NoHostedExample();

  @override
  bool operator ==(Object other) => other is NoHostedExample;

  @override
  int get hashCode => (NoHostedExample).hashCode;

  @override
  String toString() => 'NoHostedExample()';
}

/// A hosted package's example, resolved and stamped as [package].
final class HostedExampleResolved extends HostedExample {
  /// The example resolved, its resolve stamped as [package].
  const HostedExampleResolved(this.package);

  /// What the stamp records of the example's resolve.
  final StampedPackage package;

  @override
  bool operator ==(Object other) =>
      other is HostedExampleResolved && other.package == package;

  @override
  int get hashCode => Object.hash(HostedExampleResolved, package);

  @override
  String toString() => 'HostedExampleResolved($package)';
}

/// A hosted package's example, left unresolved for the path dependency
/// [outside].
final class HostedExampleUnresolved extends HostedExample {
  /// The example left unresolved for the path dependency [outside].
  const HostedExampleUnresolved(this.outside);

  /// The path dependency that leaves the package.
  final OutsidePath outside;

  @override
  bool operator ==(Object other) =>
      other is HostedExampleUnresolved && other.outside == outside;

  @override
  int get hashCode => Object.hash(HostedExampleUnresolved, outside);

  @override
  String toString() => 'HostedExampleUnresolved($outside)';
}
