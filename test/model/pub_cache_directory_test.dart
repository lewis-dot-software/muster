import 'package:grit/grit.dart';
import 'package:muster/src/model/claim_path.dart';
import 'package:muster/src/model/os.dart';
import 'package:muster/src/model/pub_cache_directory.dart';
import 'package:test/test.dart';

/// The pub cache [variables] name on [os].
String? _cache(Map<String, String> variables, {Os os = .posix}) =>
    PubCacheDirectory.of((variables: variables, os: os))?.path;

void main() {
  test('PUB_CACHE is the cache where it is set', () {
    expect(_cache({'PUB_CACHE': '/c', 'HOME': '/h'}), '/c');
  });

  test('HOME holds the cache as `.pub-cache` where PUB_CACHE is unset', () {
    expect(_cache({'HOME': '/h', 'LOCALAPPDATA': r'C:\l'}), '/h/.pub-cache');
  });

  test('no cache where the variable that decides is set empty, as pub takes '
      'it', () {
    expect(_cache({'PUB_CACHE': '', 'HOME': '/h'}), isNull);
    expect(_cache({'HOME': ''}), isNull);
    expect(_cache({'LOCALAPPDATA': ''}, os: .windows), isNull);
  });

  test('LOCALAPPDATA holds the cache on Windows as `Pub\\Cache`, in its '
      'separators', () {
    expect(
      _cache({
        'LOCALAPPDATA': r'C:\Users\u\AppData\Local',
        'HOME': '/h',
      }, os: .windows),
      r'C:\Users\u\AppData\Local\Pub\Cache',
    );
  });

  test('no cache on Windows where LOCALAPPDATA and PUB_CACHE are unset', () {
    expect(_cache({'HOME': '/h'}, os: .windows), isNull);
  });

  test("the claim on the cache is `muster.claim` inside it, in its system's "
      'separators', () {
    expect(
      ClaimPath.ofPubCache(.of((variables: {'PUB_CACHE': '/c'}, os: .posix))!)
          .path,
      '/c/muster.claim',
    );
    expect(
      ClaimPath.ofPubCache(
        .of((variables: {'LOCALAPPDATA': r'C:\l'}, os: .windows))!,
      ).path,
      r'C:\l\Pub\Cache\muster.claim',
    );
  });

  property('STO-32: The pub cache is: `PUB_CACHE` on either system where it '
      'is set, else on Windows `Pub\\Cache` under `LOCALAPPDATA`, elsewhere '
      '`.pub-cache` under `HOME`, none where the variable that decides is '
      'unset or set empty, and nothing else set moving it.', (Draw draw) {
    final Os os = draw(.element(Os.values), label: 'os');
    final Map<String, String> variables = {
      for (final String name in [
        'PUB_CACHE',
        'HOME',
        'LOCALAPPDATA',
        'MUSTER_CACHE',
        'XDG_CACHE_HOME',
        'APPDATA',
      ])
        if (draw(
              .oneOf([
                .element(<String?>[null, '', 'x', '/x', r'C:\x']),
                .string(alphabet: .of(r'aZ09/\ .:-_'), minLength: 1),
              ]),
              label: name,
            )
            case final String value)
          name: value,
    };
    final (String? decides, List<String> parts) = switch ((
      os,
      variables['PUB_CACHE'],
    )) {
      (_, final String cache) => (cache, const <String>[]),
      (.windows, null) => (variables['LOCALAPPDATA'], const ['Pub', 'Cache']),
      (.posix, null) => (variables['HOME'], const ['.pub-cache']),
    };
    final String? expected = switch (decides) {
      null || '' => null,
      final String path => os.paths.joinAll([path, ...parts]),
    };
    expect(_cache(variables, os: os), expected);
  });
}
