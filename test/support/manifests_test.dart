import 'package:test/test.dart';

import 'manifests.dart';

void main() {
  test('A text YAML reads bare as the string it is, or as a number, a bool '
      'or a null its text spells, reads bare.', () {
    for (final String text in [
      'pkgs',
      'https://example.com/a.git',
      '1',
      '0x1f',
      '1e5',
      '0' * 40,
      'true',
      'null',
      '~',
    ]) {
      expect(readsBare(text), isTrue, reason: text);
    }
  });

  test('A text with a space at either end does not read bare, since a plain '
      'scalar drops it.', () {
    for (final String text in ['${'0' * 63} ', ' ${'0' * 63}', 'a ', ' a']) {
      expect(readsBare(text), isFalse, reason: text);
    }
  });

  test('A text YAML reads bare as another string, or as no plain scalar, '
      'does not read bare.', () {
    for (final String text in [
      'a #b',
      '"a"',
      "'a'",
      '- a',
      'a: b',
      '',
      'a\nb',
    ]) {
      expect(readsBare(text), isFalse, reason: text);
    }
  });

  test('A flow layout writes bare each text that reads bare, a space after '
      'each key and value.', () {
    expect(
      renderManifest(
        [
          ('app', [('root', '12'), ('git', 'a')]),
        ],
        writing: .plain,
        layout: .flow,
      ),
      'codebases: {app : {root : 12 , git : a } }\n',
    );
  });

  test('A flow layout quotes a text holding a flow indicator, though it '
      'reads bare in a block.', () {
    for (final String text in ['a,b', 'a[b', 'a]b', 'a{b', 'a}b']) {
      expect(
        renderManifest(
          [
            ('app', [('root', text)]),
          ],
          writing: .plain,
          layout: .flow,
        ),
        'codebases: {app : {root : "$text" } }\n',
        reason: text,
      );
    }
  });
}
