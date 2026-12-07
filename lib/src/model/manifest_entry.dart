import 'codebase.dart';
import 'manifest_path.dart';

/// A codebase as a load read it: the `codebase` its manifest's entry names,
/// every value a resolve turns on among it, and the `manifest` that names it.
typedef ManifestEntry = ({Codebase codebase, ManifestPath manifest});
