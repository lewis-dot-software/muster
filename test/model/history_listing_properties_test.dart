import 'package:grit/grit.dart';
import 'package:muster/src/model/commit.dart';
import 'package:muster/src/model/read_changed.dart';
import 'package:muster/src/model/read_commits.dart';
import 'package:muster/src/model/read_parents.dart';
import 'package:muster/src/model/repo_path.dart';
import 'package:test/test.dart';

import '../support/manifests.dart';

/// A commit by a full hash, SHA-1's or SHA-256's.
final Gen<Commit> _commit = .build(
  (Draw draw) => .parse(draw(hexOfLength(draw(.element([40, 64])))))!,
);

/// A path as git may list one: never empty, and holding any of the
/// characters a path may, a space, a line feed and a letter outside ASCII
/// among them.
final Gen<String> _path = .string(
  alphabet: .of('ab/. \né*'),
  minLength: 1,
  maxLength: 8,
);

/// A line that names no commit by its full hash.
final Gen<String> _notAHash = .build(
  (Draw draw) => switch (draw(.integer(min: 0, max: 3))) {
    0 => '',
    1 => draw(hexOfLength(draw(.integer(min: 1, max: 39)))),
    2 => draw(hexOfLength(40)).toUpperCase().replaceAll(RegExp('[0-9]'), 'A'),
    _ => '${draw(hexOfLength(40))} ',
  },
);

void main() {
  property(
    "STO-31: A history's listing: reads back as git writes it, of commits a "
    "line each, of a commit's parents a line opening on the commit, and of "
    'paths each ended by a NUL, and reads as none where it holds a line or '
    'a parent that is no full hash, a line opening on another commit, or an '
    'empty path.',
    (Draw draw) {
      final List<Commit> commits = draw(.list(_commit, maxLength: 5));
      final bool ended = draw(.boolean(), label: 'ended');
      final String listing = commits.map((Commit c) => '${c.hash}\n').join();
      expect(
        readCommits(
          ended || listing.isEmpty
              ? listing
              : listing.substring(0, listing.length - 1),
        ),
        commits,
      );
      final Commit commit = draw(_commit, label: 'commit');
      final String line = [
        commit.hash,
        for (final Commit parent in commits) parent.hash,
      ].join(' ');
      expect(readParents(commit, ended ? '$line\n' : line), commits);
      final Set<String> paths = draw(.set(_path, maxSize: 5), label: 'paths');
      expect(readChanged(paths.map((String p) => '$p\x00').join()), {
        for (final String path in paths) RepoPath.listed(path),
      });

      final String bad = draw(_notAHash, label: 'bad');
      final int at = draw(.integer(min: 0, max: commits.length), label: 'at');
      final List<String> lines = [for (final Commit c in commits) c.hash]
        ..insert(at, bad);
      expect(readCommits('${lines.join('\n')}\n'), isNull);
      expect(readParents(commit, '${commit.hash} $bad'), isNull);
      final Commit other = draw(_commit, label: 'other');
      if (other != commit) {
        expect(readParents(commit, '${other.hash}\n'), isNull);
      }
      final List<String> withEmpty = [...paths]
        ..insert(at % (paths.length + 1), '');
      expect(readChanged(withEmpty.map((String p) => '$p\x00').join()), isNull);
      if (paths.isNotEmpty) {
        expect(readChanged(paths.join('\x00')), isNull);
      }
    },
  );
}
