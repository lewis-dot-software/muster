import 'package.dart';
import 'sdk_version.dart';
import 'stamped_codebase.dart';
import 'stamped_package.dart';

/// The record a checkout carries of what resolved it: its codebase as its
/// manifest names it, with what a resolve of its [kind] alone leaves, every
/// value the resolve turns on among the codebase's own, each of its
/// [packages] with its lock and the package config it wrote, the root's
/// always among them and the example's never beside an example left
/// unresolved, and the [sdk] that resolved it.
typedef Stamp = ({
  StampedCodebase kind,
  Map<Package, StampedPackage> packages,
  SdkVersion sdk,
});
