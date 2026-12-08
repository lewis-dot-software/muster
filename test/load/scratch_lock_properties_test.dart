import 'dart:io';

import 'package:grit/grit.dart';
import 'package:muster/muster.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/git_shrinks.dart';
import '../support/git.dart';
import '../support/hosted.dart';
import '../support/loads.dart';
import '../support/origin.dart';
import '../support/package_server.dart';
import '../support/packages.dart';
import '../support/spy_runner.dart';

/// A constraint on `leaf` a commit may hold, beside the versions served
/// that it allows, oldest first.
enum _Constraint {
  /// Any version of the first major.
  caret('^1.0.0', ['1.0.0', '1.1.0']),

  /// The first minor's successor alone, of the first major.
  minor('>=1.1.0 <2.0.0', ['1.1.0']),

  /// The second major.
  major('^2.0.0', ['2.0.0']),

  /// Any version.
  any('any', ['1.0.0', '1.1.0', '2.0.0']);

  const _Constraint(this.text, this.allows);

  /// The constraint as a pubspec writes it.
  final String text;

  /// The versions served that it allows, oldest first.
  final List<String> allows;
}

/// The versions of `leaf` served, oldest first.
const List<String> _served = ['1.0.0', '1.1.0', '2.0.0'];

/// The files of a commit of the package `app` depending on `leaf` by
/// [constraint], its own lock pinning `leaf` at [locked] from [server].
Map<String, String> _leafFiles(
  _Constraint constraint,
  String locked,
  PackageServer server,
) => {
  'pubspec.yaml': hostedPubspec(
    'app',
    '1.0.0',
    dependencies: {'leaf': constraint.text},
  ),
  'pubspec.lock': servedLock('leaf', locked, server),
};

void main() {
  property(
    "LOA-20: A scratch made on its checkout's lock resolves on that lock, "
    'by one resolve at each move: at its pin it holds the `pubspec.lock` its '
    'checkout holds, and at each commit it moves to it pins each hosted '
    "package at that lock's version where the commit's constraints allow "
    'it, and else at the newest they allow.',
    (Draw draw) async {
      final GitLock lock = draw(.element(GitLock.values), label: 'lock');
      final List<_Constraint> history = draw(
        .list(.element(_Constraint.values), minLength: 1, maxLength: 3),
        label: 'history',
      );
      final List<int> moves = draw(
        .list(
          .integer(min: 0, max: history.length - 1),
          minLength: 1,
          maxLength: 3,
        ),
        label: 'moves',
      );
      await inTemp((Directory temp) async {
        final PackageServer server = await .start();
        try {
          for (final String version in _served) {
            serveLeaf(server, 'leaf', version);
          }
          final SpyRunner runner = .new({
            ...hermetic(temp),
            ...pubVariables(temp, server),
          });
          final Origin origin = await .make(temp, runner);
          // Each commit's own lock pins the newest version its constraint
          // allows, and the pin's the oldest, so neither is the other.
          final List<Commit> commits = [];
          Commit? parent;
          for (final _Constraint constraint in history) {
            parent = await origin.commit(
              parent,
              _leafFiles(constraint, constraint.allows.last, server),
            );
            commits.add(parent);
          }
          final Commit pin = await origin.commit(
            parent,
            _leafFiles(.caret, '1.0.0', server),
          );
          await origin.ref('refs/heads/main', pin);
          final GitCodebase app = codebaseOf(origin, pin, lock: lock);
          await writeManifest(atRoot(temp), [app]);
          switch (lock) {
            case .commit:
              break;
            case .kept:
              await loaderIn(temp, runner).lock();
          }
          final Muster muster = switch (await loaderIn(temp, runner).load()) {
            Loaded(:final Muster muster) => muster,
            Refused(:final LoadRefusal reason) => fail('refused: $reason'),
          };
          final Scratch scratch = switch (await muster.scratch(
            app.name,
            lock: .checkout,
          )) {
            Scratched(:final Scratch scratch) => scratch,
            final ScratchOutcome made &&
                (NotNamed() || NotGit() || ScratchFailed()) =>
              fail('$made'),
          };
          try {
            final List<int> checkoutLock = await File(
              p.join(checkoutAt(temp, 'app'), 'pubspec.lock'),
            ).readAsBytes();
            expect(
              await File(scratch.package.lock.path).readAsBytes(),
              checkoutLock,
            );
            final String pinned = await leafIn(scratch.package);
            for (final int to in moves) {
              runner.commands.clear();
              expect(await scratch.move(commits[to]), isA<Moved>());
              expect(
                runner.given.where((String given) => given.contains('pub get')),
                hasLength(1),
              );
              final List<String> allows = history[to].allows;
              expect(
                await leafIn(scratch.package),
                allows.contains(pinned) ? pinned : allows.last,
              );
            }
          } finally {
            expect(await scratch.dispose(), isA<Disposed>());
          }
        } finally {
          await server.close();
        }
      });
    },
    settings: .new(runs: 10, shrinkSteps: gitShrinks),
  );
}
