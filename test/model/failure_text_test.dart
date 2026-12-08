import 'package:muster/muster.dart';
import 'package:test/test.dart';

import '../support/locks.dart';
import '../support/manifests.dart';

final String _sha1 = 'ab' * 20;

/// A case of a failure's text: the `failure`, and the `line` it reads as.
typedef _Case = (FetchFailure failure, String line);

void main() {
  group('a failure reads as one line naming what it carries:', () {
    final GitCodebase app = codebase('app', '/srv/a.git', _sha1, '.', .dart);
    final KeptLockPath lock = keptOf('/consumer/muster.yaml', app);
    final Map<String, _Case> cases = {
      'a command, its exit code, and each stream quoted onto the line': (
        const CommandFailed(
          (executable: .dart, arguments: ['pub', 'get']),
          65,
          'Resolving dependencies...\n',
          'Because app depends on b\nversion solving failed.\n',
        ),
        r'dart pub get exited 65, stdout: Resolving dependencies..., '
            r'stderr: "Because app depends on b\nversion solving failed."',
      ),
      'a command whose streams are white space alone, its exit code alone': (
        const CommandFailed(
          (executable: .git, arguments: ['fetch', 'origin']),
          128,
          ' \n',
          '',
        ),
        'git fetch origin exited 128',
      ),
      'a command whose argument breaks a line, quoted': (
        const CommandFailed(
          (executable: .git, arguments: ['clone', 'a\nb']),
          1,
          '',
          'fatal: no',
        ),
        r'"git clone a\nb" exited 1, stderr: fatal: no',
      ),
      'an executable that could not start': (
        const Unstartable(.flutter),
        'flutter could not start',
      ),
      "a file act's path and the system's reason": (
        const StoreFailed('/consumer/app', 'Permission denied'),
        '/consumer/app: Permission denied',
      ),
      'a fetch that did not bring its commit': (
        PinMissing(app.url, app.commit),
        '/srv/a.git: its fetch did not bring $_sha1',
      ),
      'a kept lock that is not there, and what to run to write it': (
        Unlocked(lock),
        'no kept lock at ${lock.path}: run muster lock on the manifest that '
            'names this codebase',
      ),
    };
    for (final MapEntry(key: String name, value: (failure, line))
        in cases.entries) {
      test(name, () => expect('$failure', line));
    }
  });

  test('an act failure reads as its fetch failure', () {
    const ActFailure act = StoreFailed('/consumer/app', 'Permission denied');
    expect('$act', '/consumer/app: Permission denied');
  });
}
