import 'package:muster/src/model/host_failure_line.dart';
import 'package:test/test.dart';

void main() {
  test("gives the line naming a host's socket error, trimmed", () {
    expect(
      hostFailureLine(
        'Resolving dependencies...\n'
        '  Got socket error trying to find package path at '
        'http://127.0.0.1:9.\n'
        'Failed to update packages.\n',
      ),
      'Got socket error trying to find package path at http://127.0.0.1:9.',
    );
  });

  test('gives the first line where two say a host failed', () {
    expect(
      hostFailureLine(
        'Got TLS error trying to find package a at x.\n'
        'Got socket error trying to find package b at x.\n',
      ),
      'Got TLS error trying to find package a at x.',
    );
  });

  for (final String line in [
    'Got TLS error trying to find package path at x.',
    "Because app depends on b any which doesn't exist (Got badly formatted "
        'response trying to find package b at http://127.0.0.1:8131), '
        'version solving failed.',
    '503 Service Unavailable trying to find package b at '
        'http://127.0.0.1:8131.',
    '429 Status 429 trying to find package b at http://127.0.0.1:8131.',
    "fatal: unable to access 'http://127.0.0.1:8131/b.git/': The requested "
        'URL returned error: 503',
    'Connection closed before full header was received, '
        'uri=http://127.0.0.1:8131/api/packages/b',
    'Failed to fetch advisories for "b" from "https://pub.dev".',
    'Failed host lookup: \'pub.dev\'',
    "fatal: unable to access 'https://example.com/b.git/': Could not "
        'resolve host: example.com',
    "fatal: unable to access 'http://127.0.0.1:9/b.git/': Failed to "
        "connect to 127.0.0.1 port 9 after 0 ms: Couldn't connect to server",
    "fatal: unable to access 'http://127.0.0.1:9/b.git/': Empty reply from "
        'server',
    'ssh: connect to host example.com port 22: Connection refused',
    'Connection reset by peer',
    'Operation timed out',
    'Network is unreachable',
    'HandshakeException: Connection terminated during handshake',
    'Downloaded archive for b-1.0.0 had wrong content-hash.',
    'Package archive for b 1.0.0 downloaded from '
        '"http://127.0.0.1:8131/packages/b/versions/1.0.0.tar.gz" has '
        '"x-goog-hash: crc32c=0", which doesn\'t match the checksum of the '
        'archive downloaded.',
    'Package archive "b-1.0.0.tar.gz" has a malformed CRC32C checksum in its '
        'response headers',
    'Failed to extract `/tmp/pub_x/b-1.0.0.tar.gz`: Filter error, bad data.',
  ]) {
    test('gives the line pub writes for a host that failed it: $line', () {
      expect(hostFailureLine('Resolving dependencies...\n$line\n'), line);
    });
  }

  test('names a status line exactly where pub retries its status as the '
      "host's own failure: 408, 429 and every 5xx", () {
    for (int status = 100; status < 600; status++) {
      for (final String line in [
        '$status Reason trying to find package b at http://127.0.0.1:8131.',
        "fatal: unable to access 'http://127.0.0.1:8131/b.git/': The "
            'requested URL returned error: $status',
      ]) {
        expect(
          hostFailureLine(line),
          status == 408 || status == 429 || status >= 500 ? line : isNull,
          reason: line,
        );
      }
    }
  });

  for (final (String why, String stderr) in [
    (
      'a package its host does not have',
      "Because a depends on b any which doesn't exist (could not find "
          'package b at http://127.0.0.1:8131), version solving failed.\n',
    ),
    (
      'a solve that failed on its constraints',
      "Because a depends on path >=99.0.0 which doesn't match any versions, "
          'version solving failed.\n',
    ),
    (
      'a path dependency that is not there',
      'Because app depends on gone from path which doesn\'t exist (could '
          'not find package gone at "gone"), version solving failed.\n',
    ),
    (
      'a git dependency whose repo asks for credentials',
      "fatal: could not read Username for 'https://github.com': Device not "
          'configured\nFailed to update packages.\n',
    ),
    ('nothing written', ''),
  ]) {
    test('gives null for $why', () {
      expect(hostFailureLine(stderr), isNull);
    });
  }
}
