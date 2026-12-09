/// What a toolchain's `pub get` writes where a host did not answer it,
/// dropped it or answered with a response it could not read, git's own
/// lines among them, or where pub.dev failed its fetch of a package's
/// advisories, at any status.
const List<String> _unreached = [
  'Got socket error',
  'Got TLS error',
  'Got badly formatted response',
  'Failed to fetch advisories for',
  'Failed host lookup',
  'Could not resolve host',
  'Failed to connect to',
  "Couldn't connect to server",
  'Empty reply from server',
  'Connection refused',
  'Connection reset',
  'Connection closed',
  'timed out',
  'Network is unreachable',
  'HandshakeException',
];

/// The lines `pub get` writes where a host answered with a status pub
/// retries as the host's own failure, a request's timeout, a rate limit or a
/// server's error: pub's own for a hosted package, whatever reason phrase
/// the host sent, and git's for a git one.
final List<RegExp> _failed = [
  .new(r'^(?:408|429|5\d\d) .* trying to find package '),
  .new(r'The requested URL returned error: (?:408|429|5\d\d)$'),
];

/// The lines `pub get` writes where a host served a package archive pub
/// would not take: one whose bytes its listing's content-hash or its
/// `x-goog-hash` checksum does not name, one whose checksum header pub could
/// not read, or one pub could not extract.
final List<RegExp> _corrupt = [
  .new(r'^Downloaded archive for \S+ had wrong content-hash\.$'),
  .new(r'^Package archive for .+ downloaded from ".+" has "x-goog-hash: '),
  .new(r'^Package archive ".+" has a malformed CRC32C checksum '),
  .new(r'^Failed to extract `.+`: '),
];

/// The first line of a toolchain's `pub get` [stderr] that says a host did
/// not answer it, answered with its own failure or served an archive pub
/// would not take, trimmed, or null where none does.
String? hostFailureLine(String stderr) {
  for (final String line in stderr.split('\n')) {
    final String trimmed = line.trim();
    if (_unreached.any(trimmed.contains) ||
        _failed
            .followedBy(_corrupt)
            .any((RegExp failed) => failed.hasMatch(trimmed))) {
      return trimmed;
    }
  }
  return null;
}
