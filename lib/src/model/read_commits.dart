import 'commit.dart';

/// The commits of [listing], a line per commit as `git rev-list` writes
/// them, in its order, or null where a line names no commit by its full
/// hash.
List<Commit>? readCommits(String listing) {
  final List<Commit> commits = [];
  for (final String line in _linesOf(listing)) {
    switch (Commit.parse(line)) {
      case final Commit commit:
        commits.add(commit);
      case null:
        return null;
    }
  }
  return commits;
}

/// The lines of [listing], each ended by a line feed, the last one's
/// optional.
List<String> _linesOf(String listing) {
  if (listing.isEmpty) {
    return const [];
  }
  final List<String> lines = listing.split('\n');
  return lines.last.isEmpty ? lines.sublist(0, lines.length - 1) : lines;
}
