import 'sdk_version.dart';
import 'stamped_codebase.dart';
import 'stamped_package.dart';

/// The record a checkout carries of what resolved it: its codebase as its
/// manifest names it, with what a resolve of its [kind] alone leaves, its
/// example among it, every value the resolve turns on among the codebase's
/// own, its [root] package with its lock and the package config it wrote,
/// and the [sdk] that resolved it.
typedef Stamp = ({StampedCodebase kind, StampedPackage root, SdkVersion sdk});
