import 'dart:io';

import 'package:grit/grit.dart';
import 'package:muster/muster.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/git.dart';
import '../support/git_shrinks.dart';
import '../support/loads.dart';
import '../support/origin.dart';
import '../support/packages.dart';
import '../support/scratches.dart';
import '../support/spy_runner.dart';

/// What a commit a scratch moves to holds at its codebase's root.
enum _Held {
  /// A package that resolves.
  resolves,

  /// No `pubspec.yaml`.
  noPackage,

  /// A package whose path dependency is not there, so it does not resolve.
  unresolvable,
}

/// The files of a commit holding what [held] says at [root], beside a file
/// of the commit's [index] of its own, so no two commits are one.
Map<String, String> _heldFiles(_Held held, String root, int index) => {
  ...switch (held) {
    .resolves => packageFiles('app', at: root),
    .noPackage => {p.posix.normalize('$root/README.md'): 'no package\n'},
    .unresolvable => {
      p.posix.normalize('$root/pubspec.yaml'):
          '${pubspecOf('app')}dependencies:\n  gone:\n    path: gone\n',
    },
  },
  'commit$index.txt': '$index\n',
};

void main() {
  property(
    "LOA-19: A scratch moved to a commit of its URL's stands at that commit "
    'and comes back: `Moved`, its package resolved, where the commit holds a '
    'package that resolves, `NoPackage`, nothing resolved, where the commit '
    "holds no `pubspec.yaml` at its codebase's root, or `Unresolved` for its "
    "toolchain's failure, nothing resolved, where its package does not "
    'resolve.',
    (Draw draw) async {
      final String root = draw(.element(['.', 'packages/app']), label: 'root');
      final List<_Held> history = draw(
        .list(.element(_Held.values), minLength: 1, maxLength: 4),
        label: 'history',
      );
      final List<int> moves = draw(
        .list(
          .integer(min: 0, max: history.length - 1),
          minLength: 1,
          maxLength: 4,
        ),
        label: 'moves',
      );
      await inTemp((Directory temp) async {
        final SpyRunner runner = .new(hermetic(temp));
        final Origin origin = await .make(temp, runner);
        // The pin comes first, a package that resolves, so the load fetches.
        Commit parent = await origin.commit(
          null,
          _heldFiles(.resolves, root, -1),
        );
        final GitCodebase app = codebaseOf(origin, parent, root: root);
        final List<Commit> commits = [];
        for (final (int i, _Held held) in history.indexed) {
          parent = await origin.commit(parent, _heldFiles(held, root, i));
          commits.add(parent);
        }
        await origin.ref('refs/heads/main', parent);
        await writeManifest(atRoot(temp), [app]);
        final Muster muster = switch (await loaderIn(temp, runner).load()) {
          Loaded(:final Muster muster) => muster,
          Refused(:final LoadRefusal reason) => fail('refused: $reason'),
        };
        final Scratch scratch = switch (await muster.scratch(app.name)) {
          Scratched(:final Scratch scratch) => scratch,
          final Scratching made => fail('$made'),
        };
        try {
          for (final int to in moves) {
            final Move move = await scratch.move(commits[to]);
            switch (history[to]) {
              case .resolves:
                expect(move, isA<Moved>());
              case .noPackage:
                expect(move, isA<NoPackage>());
              case .unresolvable:
                expect(
                  move,
                  isA<Unresolved>().having(
                    (Unresolved u) => u.failure,
                    'failure',
                    isA<CommandFailed>().having(
                      (CommandFailed c) => c.command.executable,
                      'executable',
                      Executable.dart,
                    ),
                  ),
                );
            }
            expect(
              await headOf(scratch.package.path, runner),
              commits[to].hash,
            );
            expect(
              await resolvedAt(scratch.package.path),
              history[to] == .resolves,
            );
          }
        } finally {
          expect(await scratch.dispose(), isA<Disposed>());
        }
      });
    },
    settings: .new(runs: 10, shrinkSteps: gitShrinks),
  );
}
