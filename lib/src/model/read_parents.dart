import 'commit.dart';

/// The parents of [commit], in order, from [listing], the one line
/// `git rev-list --parents --no-walk` writes for it, or null where that line
/// does not open on [commit] or names any parent by other than its full
/// hash.
List<Commit>? readParents(Commit commit, String listing) {
  final String line = listing.endsWith('\n')
      ? listing.substring(0, listing.length - 1)
      : listing;
  final List<String> hashes = line.split(' ');
  if (Commit.parse(hashes.first) != commit) {
    return null;
  }
  final List<Commit> parents = [];
  for (final String hash in hashes.skip(1)) {
    switch (Commit.parse(hash)) {
      case final Commit parent:
        parents.add(parent);
      case null:
        return null;
    }
  }
  return parents;
}
