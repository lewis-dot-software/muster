import 'dart:convert';

import 'package:muster/src/model/content_hash.dart';
import 'package:muster/src/model/git_codebase.dart';
import 'package:muster/src/model/hosted_example.dart';
import 'package:muster/src/model/parse_stamp.dart';
import 'package:muster/src/model/render_stamp.dart';
import 'package:muster/src/model/stamp.dart';
import 'package:muster/src/model/stamped_codebase.dart';
import 'package:test/test.dart';

import '../support/manifests.dart';
import '../support/stamps.dart';

void main() {
  final ContentHash hash = .of([1]);

  final GitCodebase app = codebase(
    'app',
    'https://example.com/app.git',
    'a' * 40,
    '.',
    .dart,
  );

  final Stamp git = stampOf(StampedGit(app, edits: null, example: null), (
    source: .committed,
    lock: hash,
    packageConfig: hash,
  ), .parse('3.13.7')!);

  final Stamp keptGit = stampOf(
    StampedGit(
      codebase(
        'app',
        'https://example.com/app.git',
        'a' * 40,
        '.',
        .flutter,
        lock: .kept,
      ),
      edits: hash,
      example: null,
    ),
    (source: .kept, lock: hash, packageConfig: hash),
    .parse('3.50.2')!,
  );

  final Stamp hostedStamp = stampOf(
    StampedHosted(
      hosted('dio', 'dio', '5.9.0', .asDependency, .flutter),
      example: HostedExampleResolved((
        source: .kept,
        lock: hash,
        packageConfig: hash,
      )),
    ),
    (source: .kept, lock: hash, packageConfig: hash),
    .parse('3.38.1')!,
  );

  /// [stamp]'s JSON object, as `renderStamp` writes it.
  Map<String, Object?> jsonOf(Stamp stamp) =>
      jsonDecode(renderStamp(stamp)) as Map<String, Object?>;

  test('a stamp of either kind as written is read back', () {
    for (final Stamp stamp in [git, keptGit, hostedStamp]) {
      expect(parseStamp(jsonEncode(jsonOf(stamp))), sameStamp(stamp));
    }
  });

  test('a hosted stamp of a package pub takes but no codebase name fits is '
      'read back', () {
    for (final String package in ['_fe_analyzer_shared', 'Dio', 'a.b']) {
      final Stamp stamp = stampOf(
        StampedHosted(
          hosted('dio', package, '5.9.0', .alone, .dart),
          example: const NoHostedExample(),
        ),
        (source: .kept, lock: hash, packageConfig: hash),
        .parse('3.13.7')!,
      );
      expect(
        parseStamp(jsonEncode(jsonOf(stamp))),
        sameStamp(stamp),
        reason: package,
      );
    }
  });

  test('a git stamp names its URL, commit, root and lock, and no unresolved '
      'example', () {
    expect(jsonOf(git), {
      'name': 'app',
      'git': 'https://example.com/app.git',
      'commit': 'a' * 40,
      'root': '.',
      'lock': 'commit',
      'toolchain': 'dart',
      'sdk': '3.13.7',
      'packages': {
        'root': {
          'source': 'committed',
          'lock': hash.hex,
          'packageConfig': hash.hex,
        },
      },
      'unresolved': null,
      'edits': null,
    });
    expect(jsonOf(keptGit)['lock'], 'kept');
  });

  test('a hosted stamp names its package, version and resolution, and no '
      'lock', () {
    expect(jsonOf(hostedStamp), {
      'name': 'dio',
      'hosted': 'dio',
      'version': '5.9.0',
      'resolution': 'as-dependency',
      'lock': null,
      'toolchain': 'flutter',
      'sdk': '3.38.1',
      'packages': {
        'root': {'source': 'kept', 'lock': hash.hex, 'packageConfig': hash.hex},
        'example': {
          'source': 'kept',
          'lock': hash.hex,
          'packageConfig': hash.hex,
        },
      },
      'unresolved': null,
      'edits': null,
    });
  });

  test('a git stamp of a resolve that edited its tracked files names their '
      'hash, and is read back', () {
    final Stamp edited = stampOf(
      StampedGit(app, edits: .of([2]), example: null),
      git.root,
      git.sdk,
    );
    expect(jsonOf(edited)['edits'], ContentHash.of([2]).hex);
    expect(parseStamp(jsonEncode(jsonOf(edited))), sameStamp(edited));
  });

  final Stamp unresolvedStamp = stampOf(
    StampedHosted(
      hosted('freezed', 'freezed', '4.0.3', .alone, .dart),
      example: HostedExampleUnresolved((
        dependency: .parse('freezed_annotation')!,
        path: '../../freezed_annotation',
      )),
    ),
    (source: .kept, lock: hash, packageConfig: hash),
    .parse('3.38.1')!,
  );

  test('a stamp of an example left unresolved names its path dependency, and '
      'is read back', () {
    expect(jsonOf(unresolvedStamp)['unresolved'], {
      'dependency': 'freezed_annotation',
      'path': '../../freezed_annotation',
    });
    expect(
      parseStamp(jsonEncode(jsonOf(unresolvedStamp))),
      sameStamp(unresolvedStamp),
    );
  });

  test('text that holds no stamp reads as none', () {
    final Map<String, Object?> rootless = jsonOf(git)
      ..['packages'] = <String, Object?>{};
    final Map<String, Object?> extra = jsonOf(git)..['depth'] = 1;
    final Map<String, Object?> nameless = jsonOf(git)..remove('name');
    final Map<String, Object?> badName = jsonOf(git)..['name'] = 'App';
    final Map<String, Object?> badHash = jsonOf(git)
      ..['packages'] = {
        'root': {'source': 'kept', 'lock': 'abc', 'packageConfig': hash.hex},
      };
    final Map<String, Object?> unknownPackage = jsonOf(git)
      ..['packages'] = {
        'root': {'source': 'kept', 'lock': hash.hex, 'packageConfig': hash.hex},
        'docs': {'source': 'kept', 'lock': hash.hex, 'packageConfig': hash.hex},
      };
    final Map<String, Object?> badToolchain = jsonOf(git)..['toolchain'] = 'go';
    final Map<String, Object?> bothKinds = {
      ...jsonOf(git),
      'hosted': 'dio',
      'version': '5.9.0',
      'resolution': 'alone',
    };
    final Map<String, Object?> gitAndVersion = jsonOf(git)
      ..remove('root')
      ..['version'] = '5.9.0';
    final Map<String, Object?> badVersion = jsonOf(hostedStamp)
      ..['version'] = 'five';
    final Map<String, Object?> badResolution = jsonOf(hostedStamp)
      ..['resolution'] = 'asDependency';
    final Map<String, Object?> badPackage = jsonOf(hostedStamp)
      ..['hosted'] = 'my-dio';
    final Map<String, Object?> reservedPackage = jsonOf(hostedStamp)
      ..['hosted'] = 'class';
    final Map<String, Object?> unresolvedLeftOut = jsonOf(git)
      ..remove('unresolved');
    final Map<String, Object?> unresolvedBesideExample = jsonOf(unresolvedStamp)
      ..['packages'] = jsonOf(hostedStamp)['packages'];
    final Map<String, Object?> unresolvedBadName = jsonOf(unresolvedStamp)
      ..['unresolved'] = {'dependency': 'my-annotation', 'path': '../../x'};
    final Map<String, Object?> unresolvedExtra = jsonOf(unresolvedStamp)
      ..['unresolved'] = {
        'dependency': 'freezed_annotation',
        'path': '../../x',
        'depth': 1,
      };
    final Map<String, Object?> unresolvedPathless = jsonOf(unresolvedStamp)
      ..['unresolved'] = {'dependency': 'freezed_annotation'};
    final Map<String, Object?> unresolvedText = jsonOf(unresolvedStamp)
      ..['unresolved'] = 'freezed_annotation';
    final Map<String, Object?> lockLeftOut = jsonOf(git)..remove('lock');
    final Map<String, Object?> badLock = jsonOf(git)..['lock'] = 'committed';
    final Map<String, Object?> nullLock = jsonOf(git)..['lock'] = null;
    final Map<String, Object?> hostedLock = jsonOf(hostedStamp)
      ..['lock'] = 'kept';
    final Map<String, Object?> editsLeftOut = jsonOf(git)..remove('edits');
    final Map<String, Object?> badEdits = jsonOf(git)..['edits'] = 'abc';
    final Map<String, Object?> hostedEdits = jsonOf(hostedStamp)
      ..['edits'] = hash.hex;
    final Map<String, Object?> gitUnresolved = jsonOf(git)
      ..['unresolved'] = jsonOf(unresolvedStamp)['unresolved'];
    for (final String text in [
      '',
      jsonEncode(unresolvedLeftOut),
      jsonEncode(unresolvedBesideExample),
      jsonEncode(unresolvedBadName),
      jsonEncode(unresolvedExtra),
      jsonEncode(unresolvedPathless),
      jsonEncode(unresolvedText),
      jsonEncode(lockLeftOut),
      jsonEncode(badLock),
      jsonEncode(nullLock),
      jsonEncode(hostedLock),
      jsonEncode(editsLeftOut),
      jsonEncode(badEdits),
      jsonEncode(hostedEdits),
      jsonEncode(gitUnresolved),
      'not json',
      '[]',
      jsonEncode(rootless),
      jsonEncode(extra),
      jsonEncode(nameless),
      jsonEncode(badName),
      jsonEncode(badHash),
      jsonEncode(unknownPackage),
      jsonEncode(badToolchain),
      jsonEncode(bothKinds),
      jsonEncode(gitAndVersion),
      jsonEncode(badVersion),
      jsonEncode(badResolution),
      jsonEncode(badPackage),
      jsonEncode(reservedPackage),
    ]) {
      expect(parseStamp(text), isNull, reason: text);
    }
  });
}
