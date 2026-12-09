import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:yaml/yaml.dart';

import 'tar_gz.dart';

/// A package server on the loopback that serves pub's hosted API for the
/// packages a test gives it, so pub fetches them with no network when
/// `PUB_HOSTED_URL` names [url].
class PackageServer {
  PackageServer._(this._server) {
    _server.listen(_answer);
  }

  /// The server, listening on a port of its own, serving no package yet.
  static Future<PackageServer> start() async =>
      ._(await .bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;

  /// Each package's versions, by name, each beside its files and the
  /// pubspec its listing gives.
  final Map<String, Map<String, _Served>> _packages = {};

  /// The server's URL, as `PUB_HOSTED_URL` names it.
  String get url => 'http://127.0.0.1:${_server.port}';

  /// Serves the package [name] at [version] with [files], each path from the
  /// package's top in `/` separators beside its contents, its pubspec among
  /// them, which the listing gives too. A [listed] pubspec is the listing's
  /// in its place, as a host gives that serves an archive with none.
  void serve(
    String name,
    String version,
    Map<String, String> files, {
    String? listed,
  }) {
    (_packages[name] ??= {})[version] = (
      files: files,
      pubspec: listed ?? files['pubspec.yaml']!,
    );
  }

  /// Answers pub's listing of the package [name] with a body that is no
  /// JSON, as a host gives that pub cannot read.
  void garble(String name) => _garbled.add(name);

  /// The packages whose listing is answered with a body that is no JSON.
  final Set<String> _garbled = {};

  /// Serves each archive of the package [name] with a file more than its
  /// listing's hash is taken over, as a host gives that serves bytes its
  /// listing does not name.
  void misHash(String name) => _misHashed.add(name);

  /// The packages whose archives are served with a file their listing's hash
  /// is not taken over.
  final Set<String> _misHashed = {};

  /// Serves each archive of the package [name] beside an `x-goog-hash`
  /// header of [checksum], as a host gives that names a checksum the
  /// archive does not have, or one pub cannot read.
  void checksum(String name, String checksum) => _checksums[name] = checksum;

  /// Each package's `x-goog-hash` header value, by name.
  final Map<String, String> _checksums = {};

  /// Serves each archive of the package [name] as bytes that are no gzip,
  /// its listing's hash taken over those bytes, as a host gives that serves
  /// an archive nothing can extract.
  void breakArchive(String name) => _broken.add(name);

  /// The packages whose archives are served as bytes that are no gzip.
  final Set<String> _broken = {};

  /// Stops the server.
  Future<void> close() => _server.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    final HttpResponse response = request.response;
    switch (request.uri.pathSegments) {
      case ['api', 'packages', final String name] when _garbled.contains(name):
        response.write('no listing');
      case ['api', 'packages', final String name]
          when _packages.containsKey(name):
        response.headers.contentType = .new('application', 'vnd.pub.v2+json');
        response.write(jsonEncode(_listing(name, _packages[name]!)));
      case ['packages', final String name, 'versions', final String archive]
          when _filesOf(name, archive) != null:
        if (_checksums[name] case final String checksum) {
          response.headers.set('x-goog-hash', checksum);
        }
        response.add(_archiveOf(name, _filesOf(name, archive)!));
      default:
        response.statusCode = HttpStatus.notFound;
    }
    await response.close();
  }

  /// The listing pub reads of the package [name], whose [versions] are each
  /// beside its files.
  Map<String, Object?> _listing(String name, Map<String, _Served> versions) {
    final List<Map<String, Object?>> listed = [
      for (final MapEntry<String, _Served>(
            key: version,
            value: (:files, :pubspec),
          )
          in versions.entries)
        {
          'version': version,
          'pubspec': jsonDecode(jsonEncode(loadYaml(pubspec))),
          'archive_url': '$url/packages/$name/versions/$version$_archive',
          'archive_sha256': sha256
              .convert(
                _misHashed.contains(name)
                    ? tarGz(files)
                    : _archiveOf(name, files),
              )
              .toString(),
        },
    ];
    return {'name': name, 'latest': listed.last, 'versions': listed};
  }

  /// The bytes served as the package [name]'s archive of [files].
  List<int> _archiveOf(String name, Map<String, String> files) {
    if (_broken.contains(name)) {
      return utf8.encode('no archive');
    }
    if (_misHashed.contains(name)) {
      return tarGz({...files, 'unlisted.txt': 'not hashed\n'});
    }
    return tarGz(files);
  }

  /// The files of the package [name]'s version that [archive] names, or
  /// null where none is served.
  Map<String, String>? _filesOf(String name, String archive) {
    if (!archive.endsWith(_archive)) {
      return null;
    }
    final String version = archive.substring(
      0,
      archive.length - _archive.length,
    );
    return _packages[name]?[version]?.files;
  }
}

/// A version served: the files of its archive, and the pubspec its listing
/// gives.
typedef _Served = ({Map<String, String> files, String pubspec});

const String _archive = '.tar.gz';
