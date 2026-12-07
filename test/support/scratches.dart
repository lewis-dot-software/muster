import 'dart:io';

import 'package:muster/src/model/clone_path.dart';
import 'package:muster/src/store/ran.dart';
import 'package:muster/src/store/runner.dart';
import 'package:path/path.dart' as p;

import 'loads.dart';

/// The commit `HEAD` names in the worktree at [worktree], read by [runner].
Future<String> headOf(String worktree, Runner runner) async {
  final Ran ran = await runner.run((
    executable: .git,
    arguments: ['-C', worktree, 'rev-parse', 'HEAD'],
  ));
  return ran.stdout.trim();
}

/// The worktrees [clone] keeps a record of, less the clone itself, each
/// with its symbolic links resolved where it is there, read by [runner].
Future<List<String>> worktreesOf(ClonePath clone, Runner runner) async {
  final Ran ran = await runner.run((
    executable: .git,
    arguments: ['--git-dir=${clone.path}', 'worktree', 'list', '--porcelain'],
  ));
  final List<String> listed = [
    for (final String line in ran.stdout.split('\n'))
      if (line.startsWith('worktree ')) line.substring('worktree '.length),
  ];
  return [
    for (final String path in listed.skip(1))
      await Directory(path).exists()
          ? await Directory(path).resolveSymbolicLinks()
          : path,
  ];
}

/// The path of the checkout of the codebase [name] in [temp], each symbolic
/// link along it resolved.
Future<String> resolvedCheckout(Directory temp, String name) =>
    Directory(checkoutAt(temp, name)).resolveSymbolicLinks();

/// Every directory a scratch of a test's load in [temp] leaves in its
/// temporary directory.
Future<List<String>> scratchesLeft(Directory temp) async {
  final Directory scratches = .new(scratchesIn(temp).path);
  if (!await scratches.exists()) {
    return [];
  }
  return [
    await for (final FileSystemEntity entity in scratches.list()) entity.path,
  ];
}

/// What a read of a moved scratch's files leaves out to read the files its
/// move held: `.git`, and the `.dart_tool/` and `pubspec.lock` its resolve
/// writes.
const List<String> resolveWrites = ['.git', '.dart_tool', 'pubspec.lock'];

/// Whether the package at [package] stands resolved, its package config
/// written.
Future<bool> resolvedAt(String package) =>
    File(p.join(package, '.dart_tool', 'package_config.json')).exists();
