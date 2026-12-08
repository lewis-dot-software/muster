import 'package:muster/muster.dart';
import 'package:test/test.dart';

void main() {
  test('a path parses to its normal spelling from the top, `.` the top '
      'itself', () {
    expect(RepoPath.parse('lib/./b/../a.dart')?.path, 'lib/a.dart');
    expect(RepoPath.parse('lib/')?.path, 'lib');
    expect(RepoPath.parse('.')?.path, '.');
    expect(RepoPath.parse('.'), RepoPath.of(.top));
  });

  test('a path that is empty, leaves its repo, holds a backslash or breaks '
      'a line parses to null', () {
    for (final String text in [
      '',
      '/lib',
      r'C:\lib',
      '..',
      'lib/../../a',
      r'lib\a',
      'lib\na',
    ]) {
      expect(RepoPath.parse(text), isNull, reason: text);
    }
  });
}
