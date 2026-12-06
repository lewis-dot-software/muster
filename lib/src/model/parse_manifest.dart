import 'package:yaml/yaml.dart';

import 'codebase.dart';
import 'codebase_name.dart';
import 'commit.dart';
import 'git_lock.dart';
import 'git_url.dart';
import 'key_path.dart';
import 'manifest.dart';
import 'manifest_parse.dart';
import 'manifest_refusal.dart';
import 'package_name.dart';
import 'package_version.dart';
import 'quiet_yaml_node.dart';
import 'repo_root.dart';
import 'resolution.dart';
import 'toolchain.dart';
import 'wanted.dart';
import 'written.dart';

/// Reads a manifest's [text] into its codebases, or refuses it on the first
/// fault met: the top's unknown keys, then `codebases`, then each codebase in
/// the text's order, its name, then its keys, then its kind's keys in turn,
/// each found and weighed before the next: `git`, `commit`, `root`, `lock`
/// and `toolchain` for a git codebase, and `hosted`, `version`, `resolution` and
/// `toolchain` for a hosted one.
///
/// A codebase's kind is the one its first key of a kind's own names, and a
/// key of the other kind's is one muster does not know. A codebase holding no
/// key of either kind's refuses.
///
/// A plain value YAML reads as a number, a bool or a null is taken as its
/// text, so an unquoted hash of digits alone is still a hash and a codebase
/// named `null` is still a name. A value left empty is none. An anchor or a
/// tag is no part of a value's text, so `&a 12` and `!!int 12` are `12`, an
/// alias is the text of the value it names, and a quoted value a tag reads
/// as a number, a bool or a null is none.
///
/// The text is one YAML mapping whose one key, `codebases`, maps each
/// codebase's name to its fields: a git codebase's `git` URL, its `commit`,
/// its `root`, `.` where it is left out, its `lock`, `commit` where it is
/// left out, and its `toolchain`, or a hosted
/// one's `hosted` package, its `version`, its `resolution`, `alone` where it
/// is left out, and its `toolchain`.
ManifestParse parseManifest(String text) {
  try {
    return ManifestParsed(_manifest(_document(text)));
  } on _Refusal catch (e) {
    return ManifestRefused(e.refusal);
  }
}

/// The keys a manifest's top holds.
enum _TopKey { codebases }

/// The kinds of codebase a manifest names.
enum _Kind { git, hosted }

/// The keys a codebase holds.
enum _Key {
  git,
  commit,
  root,
  lock,
  hosted,
  version,
  resolution,
  toolchain;

  /// The kind whose codebases alone hold the key, or null for a key both
  /// kinds hold.
  _Kind? get kind => switch (this) {
    .git || .commit || .root || .lock => .git,
    .hosted || .version || .resolution => .hosted,
    .toolchain => null,
  };
}

final Map<String, _TopKey> _topKeys = _TopKey.values.asNameMap();
final Map<String, _Key> _keys = _Key.values.asNameMap();

YamlNode _document(String text) {
  try {
    return quietYamlNode(text);
  } on YamlException catch (e) {
    throw _Refusal(NotYaml(_located(e)));
  }
}

/// [e]'s message after the line and column it stopped at, counted from 1,
/// with none of the source it would highlight.
String _located(YamlException e) =>
    switch ((e.span?.start.line, e.span?.start.column)) {
      (final int line, final int column) =>
        'line ${line + 1}, column ${column + 1}: ${e.message}',
      (null, _) || (_, null) => e.message,
    };

Manifest _manifest(YamlNode document) {
  final YamlMap top = _mapping(document, .top);
  for (final Object? node in top.nodes.keys) {
    final String key = _key(node as YamlNode);
    if (!_topKeys.containsKey(key)) {
      throw _Refusal(UnknownKey(.top.child(key)));
    }
  }
  final KeyPath at = .top.child(_TopKey.codebases.name);
  final YamlMap codebases = _mapping(
    top.nodes[_TopKey.codebases.name] ?? (throw _Refusal(MissingKey(at))),
    at,
  );
  return .new([
    for (final MapEntry<Object?, YamlNode>(:key, :value)
        in codebases.nodes.entries)
      _codebase(key as YamlNode, value, at),
  ]);
}

Codebase _codebase(YamlNode key, YamlNode value, KeyPath codebases) {
  final KeyPath at = codebases.child(_key(key));
  final CodebaseName name =
      switch (_text(key)) {
        final String text => .parse(text),
        null => null,
      } ??
      (throw _Refusal(BadValue(at, .codebaseName, _written(key))));
  final _Fields fields = (map: _mapping(value, at), at: at);
  return switch (_kind(fields)) {
    .git => Git((
      name: name,
      url: _field(fields, .git, .gitUrl, GitUrl.parse),
      commit: _field(fields, .commit, .fullHash, Commit.parse),
      root: _fieldOr(fields, .root, .rootInsideRepo, RepoRoot.parse, .top),
      lock: _fieldOr(fields, .lock, .gitLock, GitLock.parse, .commit),
      toolchain: _field(fields, .toolchain, .toolchain, Toolchain.parse),
    )),
    .hosted => Hosted((
      name: name,
      package: _field(fields, .hosted, .packageName, PackageName.parse),
      version: _field(fields, .version, .version, PackageVersion.parse),
      resolution: _fieldOr(
        fields,
        .resolution,
        .resolution,
        Resolution.parse,
        .alone,
      ),
      toolchain: _field(fields, .toolchain, .toolchain, Toolchain.parse),
    )),
  };
}

/// A codebase's mapping, and its path from the top.
typedef _Fields = ({YamlMap map, KeyPath at});

/// The kind of the codebase [fields] holds: the one its first key of a
/// kind's own names. Refuses on the first key, in the text's order, that
/// muster does not know or that is of the other kind's, and where no key is
/// of either kind's.
_Kind _kind(_Fields fields) {
  _Kind? kind;
  for (final Object? node in fields.map.nodes.keys) {
    final String key = _key(node as YamlNode);
    final _Key? known = _keys[key];
    if (known == null) {
      throw _Refusal(UnknownKey(fields.at.child(key)));
    }
    final _Kind? own = known.kind;
    if (own == null) {
      continue;
    }
    kind ??= own;
    if (own != kind) {
      throw _Refusal(UnknownKey(fields.at.child(key)));
    }
  }
  return kind ?? (throw _Refusal(MissingKind(fields.at)));
}

T _field<T>(
  _Fields fields,
  _Key key,
  Wanted wanted,
  T? Function(String text) parse,
) => _value(
  fields.map.nodes[key.name] ??
      (throw _Refusal(MissingKey(fields.at.child(key.name)))),
  fields.at.child(key.name),
  wanted,
  parse,
);

/// The value of [key] in [fields], or [absent] where it is left out.
T _fieldOr<T>(
  _Fields fields,
  _Key key,
  Wanted wanted,
  T? Function(String text) parse,
  T absent,
) => switch (fields.map.nodes[key.name]) {
  final YamlNode node => _value(node, fields.at.child(key.name), wanted, parse),
  null => absent,
};

YamlMap _mapping(YamlNode node, KeyPath at) => node is YamlMap
    ? node
    : throw _Refusal(BadValue(at, .mapping, _written(node)));

T _value<T>(
  YamlNode node,
  KeyPath at,
  Wanted wanted,
  T? Function(String text) parse,
) =>
    switch (_text(node)) {
      final String text => parse(text),
      null => null,
    } ??
    (throw _Refusal(BadValue(at, wanted, _written(node))));

/// The text [node] holds: a string's own, or a plain number's, bool's or
/// null's as written after its anchor and its tag, since YAML types a plain
/// scalar before muster reads it. Null for a mapping, a list, an empty value
/// or a quoted value a tag reads as other than a string.
String? _text(YamlNode node) => switch (node) {
  YamlScalar(value: final String text) => text,
  YamlScalar(value: num() || bool(), style: .PLAIN) => _content(node),
  YamlScalar(value: null, style: .PLAIN) when _content(node).isNotEmpty =>
    _content(node),
  _ => null,
};

/// [node]'s text as written after the anchor and the tag that open its
/// span, and the space, line breaks and comments that part them from it.
String _content(YamlNode node) => _spelled(node).replaceFirst(_properties, '');

/// A node's anchor and tag, in either order, each with the space, line
/// breaks and comments after it. Neither holds a space, and no plain scalar
/// opens on the `&` or `!` that opens each.
final RegExp _properties = .new(r'^(?:[&!]\S*(?:\s|#.*)*)*');

/// [node]'s text as written, less the space, tabs and line breaks its span
/// ends on, which a plain scalar's span keeps before a flow's `,`, `:` or
/// closing bracket and at a document's end, and which no plain scalar holds.
String _spelled(YamlNode node) => node.span.text.trimRight();

/// The key [node] is, as the manifest writes it: a string's own text, or
/// any other key's text as written after its anchor and its tag.
String _key(YamlNode node) => switch (node) {
  YamlScalar(value: final String text) => text,
  _ => _content(node),
};

/// What the manifest writes at [node]: a plain value's text as written, or
/// the kind of value a list, a mapping or an empty value is. An empty value
/// is a scalar of no text, or of no style, since the span of an empty
/// document holds its comments.
Written _written(YamlNode node) {
  final String text = _spelled(node);
  return switch (node) {
    YamlList() => const WrittenList(),
    YamlMap() => const WrittenMapping(),
    YamlScalar(style: .ANY) => const WrittenNothing(),
    _ when text.isEmpty => const WrittenNothing(),
    _ => WrittenText(text),
  };
}

final class _Refusal implements Exception {
  const _Refusal(this.refusal);

  final ManifestRefusal refusal;
}
