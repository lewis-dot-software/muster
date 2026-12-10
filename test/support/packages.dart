import 'dart:io';

import 'package:muster/src/model/checkout_path.dart';
import 'package:muster/src/model/commit.dart';
import 'package:muster/src/model/consumer_root.dart';
import 'package:muster/src/model/git_codebase.dart';
import 'package:muster/src/model/git_lock.dart';
import 'package:muster/src/model/toolchain.dart';
import 'package:muster/src/store/checkouts.dart';
import 'package:muster/src/store/claims.dart';
import 'package:muster/src/store/runner.dart';
import 'package:path/path.dart' as p;

import 'git.dart';
import 'locker.dart';
import 'origin.dart';

/// The pubspec of a package named [name] with no dependencies, which
/// resolves with no network.
String pubspecOf(String name) => 'name: $name\nenvironment:\n  sdk: ^3.0.0\n';

/// The lock a package of [pubspecOf] resolves to, which
/// `pub get --enforce-lockfile` holds it to.
const String lockText = 'packages: {}\nsdks:\n  dart: ">=3.0.0 <4.0.0"\n';

/// The files of a package named [name] in the directory [at] of its repo,
/// `.` for the top, its lock among them where [locked] holds.
Map<String, String> packageFiles(
  String name, {
  String at = '.',
  bool locked = true,
}) => {
  p.posix.normalize('$at/pubspec.yaml'): pubspecOf(name),
  if (locked) p.posix.normalize('$at/pubspec.lock'): lockText,
};

/// The path of [file] in [checkout], given relative to its top in `/`
/// separators.
String fileIn(CheckoutPath checkout, String file) =>
    p.joinAll([checkout.path, ...file.split('/')]);

/// The consumer's root in [temp], under which its checkouts stand.
ConsumerRoot consumerIn(Directory temp) =>
    .new(p.join(temp.path, 'consumer'), .posix);

/// The checkouts of a consumer in [temp], cloned into a cache there, their
/// processes run by [runner], each resolve and unpack held as a write to
/// the pub cache [pub] names, the machine's where it is not given, as it is
/// [runner]'s, and each toolchain's SDK version read once.
Checkouts checkoutsIn(
  Directory temp,
  Runner runner, {
  Map<String, String>? pub,
}) {
  final Claims claims = .new(testLocker);
  return .new(
    consumerIn(temp),
    cacheIn(temp, runner),
    runner,
    claims,
    .of((variables: pub ?? Platform.environment, os: .posix), claims),
    .new(runner),
  );
}

/// The checkout of the codebase `app` among [checkouts].
CheckoutPath appCheckout(Checkouts checkouts) =>
    .of(checkouts.root, .parse('app')!);

/// The codebase [name] of [origin], at a new commit holding [files] and kept
/// on a branch of its name, its [root] and [lock] as given.
Future<GitCodebase> branchedCodebase(
  Origin origin,
  String name,
  Map<String, String> files, {
  String root = '.',
  GitLock lock = .commit,
}) async {
  final Commit pin = await origin.commit(null, files);
  await origin.ref('refs/heads/$name', pin);
  return codebaseOf(origin, pin, name: name, root: root, lock: lock);
}

/// The codebase [name] of [origin], pinned at [commit], its [root], [lock]
/// and [toolchain] as given.
GitCodebase codebaseOf(
  Origin origin,
  Commit commit, {
  String name = 'app',
  String root = '.',
  GitLock lock = .commit,
  Toolchain toolchain = .dart,
}) => (
  name: .parse(name)!,
  url: origin.url,
  commit: commit,
  root: .parse(root)!,
  lock: lock,
  toolchain: toolchain,
);
