import 'environment.dart';
import 'os.dart';
import 'pub_cache_variable.dart';

/// The directory of pub's cache, which pub downloads every hosted package
/// into and every process on the machine that runs pub shares, and the
/// system whose paths it is written in.
extension type const PubCacheDirectory._(({String path, Os os}) _directory) {
  /// The cache pub takes from [environment]: `PUB_CACHE` where it is set,
  /// else `.pub-cache` under `HOME`, and on Windows `Pub\Cache` under
  /// `LOCALAPPDATA` in place of it.
  ///
  /// Null where the variable that decides is unset, as where pub has no
  /// cache to write, or set empty, as where pub's cache lies under each
  /// resolve's own working directory and no two resolves share it.
  static PubCacheDirectory? of(Environment environment) {
    final Os os = environment.os;
    String? read(PubCacheVariable name) {
      if (!name.weighedOn(os)) {
        throw StateError('${name.variable} is not weighed on ${os.name}');
      }
      return environment.variables[name.variable];
    }

    PubCacheDirectory? under(String? directory, List<String> parts) =>
        switch (directory) {
          null || '' => null,
          final String path => ._((
            path: os.paths.joinAll([path, ...parts]),
            os: os,
          )),
        };
    if (read(.pubCache) case final String cache) {
      return under(cache, const []);
    }
    return switch (os) {
      .posix => under(read(.home), const ['.pub-cache']),
      .windows => under(read(.localAppData), const ['Pub', 'Cache']),
    };
  }

  /// The directory's path.
  String get path => _directory.path;

  /// The system whose paths the directory is written in.
  Os get os => _directory.os;
}
