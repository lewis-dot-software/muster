import 'dart:io';

import 'package:grit/grit.dart';
import 'package:muster/muster.dart';
import 'package:test/test.dart';

import '../support/git.dart';
import '../support/git_shrinks.dart';
import '../support/loads.dart';
import '../support/origin.dart';
import '../support/packages.dart';
import '../support/spy_runner.dart';

/// The files a commit may hold, each drawn or not, a glob's character among
/// their names.
const List<String> _pool = ['lib/a.dart', 'lib/b/c.dart', 'README.md', 'x*'];

/// The paths a read may ask for the commits touching: a file, a directory,
/// a directory inside another, and the repo's top.
const List<String> _asked = [
  'lib',
  'lib/b',
  'lib/a.dart',
  'x*',
  'README.md',
  '.',
];

/// A commit of a drawn history: the indices of its `parents` among the
/// commits made before it, in order, and its `files`, each of [_pool] by its
/// index beside the version of its contents.
typedef _Made = ({List<int> parents, Map<int, int> files});

/// A history of one to six commits, the first a root and each after it one
/// or two parents among those before it, merges among them where [merges]
/// holds.
Gen<List<_Made>> _history({required bool merges}) => .build((Draw draw) {
  final int length = draw(.integer(min: 1, max: 6));
  return [
    for (int i = 0; i < length; i++)
      (
        parents: i == 0
            ? const <int>[]
            : merges
            ? draw(.set(.integer(min: 0, max: i - 1), minSize: 1, maxSize: 2))
                  .toList()
            : [i - 1],
        files: {
          for (final int at in draw(
            .set(.integer(min: 0, max: _pool.length - 1)),
          ))
            at: draw(.integer(min: 0, max: 2)),
        },
      ),
  ];
});

/// The files of [made], each path beside its contents.
Map<String, String> _filesOf(_Made made) => {
  for (final MapEntry<int, int>(:key, :value) in made.files.entries)
    _pool[key]: 'version $value\n',
};

/// Whether [path] is [asked] or lies under it, `.` holding every path.
bool _under(String path, String asked) =>
    asked == '.' || path == asked || path.startsWith('$asked/');

/// Whether a commit holding [files] differs under any of [asked] from one
/// holding [parent].
bool _touches(
  Map<String, String> files,
  Map<String, String> parent,
  Set<String> asked,
) => {...files.keys, ...parent.keys}.any(
  (String path) =>
      asked.any((String a) => _under(path, a)) && files[path] != parent[path],
);

/// The search of a property drawing a history.
final Settings _explore = .new(runs: 30, shrinkSteps: gitShrinks);

void main() {
  property("LOA-22: A git codebase's history reads as its repo was made: its "
      'commits are its pin and each commit the pin descends from, each once, '
      'the pin first and each before its parents, and the first count of '
      "them where one is given, each such commit's parents are those it was "
      'made with, in order, the paths two such commits differ in are those '
      'whose file '
      'one holds and the other lacks or holds otherwise, and where no commit '
      'is a merge, the commits touching paths are those whose files under '
      'any of them differ from their parent\'s, newest first.', (
    Draw draw,
  ) async {
    final bool merges = draw(.boolean(), label: 'merges');
    final List<_Made> shape = draw(_history(merges: merges), label: 'history');
    final int count = draw(.integer(min: 0, max: 7), label: 'count');
    final Set<String> asked = draw(
      .set(.element(_asked), minSize: 1),
      label: 'asked',
    );
    final int before = draw(.integer(min: 0, max: 5), label: 'before');
    final int after = draw(.integer(min: 0, max: 5), label: 'after');
    await inTemp((Directory temp) async {
      final SpyRunner runner = .new(hermetic(temp));
      final Origin origin = await .make(temp, runner);
      final List<Commit> commits = [];
      for (final _Made made in shape) {
        commits.add(
          await origin.merge([
            for (final int parent in made.parents) commits[parent],
          ], _filesOf(made)),
        );
      }
      final Commit pin = commits.last;
      // A commit past the pin, which its history never lists.
      await origin.ref('refs/heads/main', await origin.commit(pin));
      await writeManifest(atRoot(temp), [codebaseOf(origin, pin)]);
      final Muster muster = switch (await loaderIn(temp, runner).load()) {
        Loaded(:final Muster muster) => muster,
        Refused(:final LoadRefusal reason) => fail('refused: $reason'),
      };
      final History history = switch (await muster.history(.parse('app')!)) {
        HistoryOpened(:final History history) => history,
        final HistoryOutcome opened &&
            (HistoryNotNamed() || HistoryNotGit() || HistoryFailed()) =>
          fail('$opened'),
      };
      T readOf<T>(HistoryRead<T> read) => switch (read) {
        Read(:final T value) => value,
        ReadFailed(:final ActFailure failure) => fail('$failure'),
      };

      final Set<int> reached = {shape.length - 1};
      for (int i = shape.length - 1; i >= 0; i--) {
        if (reached.contains(i)) {
          reached.addAll(shape[i].parents);
        }
      }
      final List<Commit> listed = readOf(await history.commits());
      expect(listed.first, pin);
      expect(listed.toSet(), hasLength(listed.length));
      expect(listed.toSet(), {for (final int i in reached) commits[i]});
      for (final (int at, Commit commit) in listed.indexed) {
        for (final int parent in shape[commits.indexOf(commit)].parents) {
          expect(listed.indexOf(commits[parent]), greaterThan(at));
        }
      }
      expect(
        readOf(await history.commits(count: count)),
        listed.take(count).toList(),
      );

      // A commit the pin does not reach is on no ref, so the clone lacks it.
      final List<int> held = [...reached]..sort();
      for (final int i in held) {
        expect(readOf(await history.parents(commits[i])), [
          for (final int parent in shape[i].parents) commits[parent],
        ]);
      }

      final int a = held[before % held.length];
      final int b = held[after % held.length];
      final Map<String, String> filesA = _filesOf(shape[a]);
      final Map<String, String> filesB = _filesOf(shape[b]);
      expect(readOf(await history.changed(commits[a], commits[b])), {
        for (final String path in {...filesA.keys, ...filesB.keys})
          if (filesA[path] != filesB[path]) RepoPath.parse(path),
      });

      if (!merges) {
        expect(
          readOf(
            await history.touching({
              for (final String path in asked) .parse(path)!,
            }),
          ),
          [
            for (int i = shape.length - 1; i >= 0; i--)
              if (_touches(
                _filesOf(shape[i]),
                i == 0 ? const {} : _filesOf(shape[i - 1]),
                asked,
              ))
                commits[i],
          ],
        );
      }
    });
  }, settings: _explore);
}
