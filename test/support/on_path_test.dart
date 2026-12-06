import 'dart:io';

import 'package:grit/grit.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'host.dart';
import 'on_path.dart';

/// What one entry of a drawn `PATH` names.
enum _Entry {
  /// Nothing, an empty entry.
  empty,

  /// A directory that does not stand.
  missing,

  /// A directory that stands without the file.
  without,

  /// A directory that holds the file.
  holding,
}

void main() {
  property('the file found is the one in the first directory on `PATH` '
      'that holds it, as an absolute path whether the entry is relative or '
      'not, or none where no directory holds it', (Draw draw) async {
    final List<_Entry> entries = draw(
      .list(.element(_Entry.values)),
      label: 'entries',
    );
    final bool relative = draw(.boolean(), label: 'relative');
    final Directory temp = await .systemTemp.createTemp('muster-');
    try {
      final List<String> directories = [];
      String? first;
      for (final (int index, _Entry entry) in entries.indexed) {
        final String directory = p.join(temp.path, '$index');
        switch (entry) {
          case .empty:
            directories.add('');
            continue;
          case .missing:
            break;
          case .without:
            await Directory(directory).create();
          case .holding:
            await Directory(directory).create();
            await File(p.join(directory, 'tool')).writeAsString('');
            first ??= p.join(directory, 'tool');
        }
        directories.add(relative ? p.relative(directory) : directory);
      }
      expect(
        onPath('tool', (
          variables: {'PATH': directories.join(host.pathListSeparator)},
          os: host,
        )),
        first,
      );
    } finally {
      await temp.delete(recursive: true);
    }
  });

  test('an empty entry on `PATH` finds nothing in the working directory', () {
    expect(File('pubspec.yaml').existsSync(), isTrue);
    expect(
      onPath('pubspec.yaml', (
        variables: {'PATH': host.pathListSeparator},
        os: host,
      )),
      isNull,
    );
  });

  test('no `PATH` finds nothing', () {
    expect(onPath('pubspec.yaml', (variables: {}, os: host)), isNull);
  });
}
