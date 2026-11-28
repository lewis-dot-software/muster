import 'content_hash.dart';

/// What a survey read of one package a codebase could resolve, each a hash
/// of the file's contents, or null where the file is not there: the [lock]
/// in the directory its package resolves in, `muster_around` for one
/// resolved `as-dependency`, the [keptLock] beside its manifest, and the
/// [packageConfig] a resolve wrote in that directory.
typedef SurveyedPackage = ({
  ContentHash? lock,
  ContentHash? keptLock,
  ContentHash? packageConfig,
});
