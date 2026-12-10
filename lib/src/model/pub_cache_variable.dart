import 'os.dart';

/// A variable of the environment pub takes its cache's directory from, each
/// weighed on the systems [weighedOn] names.
enum PubCacheVariable {
  /// `PUB_CACHE`, the cache itself, on either system.
  pubCache('PUB_CACHE'),

  /// `HOME`, under which the cache is `.pub-cache` on a POSIX system.
  home('HOME'),

  /// `LOCALAPPDATA`, under which the cache is `Pub\Cache` on Windows.
  localAppData('LOCALAPPDATA');

  const PubCacheVariable(this.variable);

  /// The variable's name in the environment.
  final String variable;

  /// Whether pub on [os] takes its cache from this variable.
  bool weighedOn(Os os) => switch ((this, os)) {
    (.pubCache, _) => true,
    (.home, .posix) => true,
    (.home, .windows) => false,
    (.localAppData, .posix) => false,
    (.localAppData, .windows) => true,
  };
}
