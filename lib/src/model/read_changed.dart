import 'repo_path.dart';

/// The paths of [listing], each ended by a NUL as `git diff-tree -z
/// --name-only` writes them, or null where it holds an empty path or does
/// not end on a NUL.
Set<RepoPath>? readChanged(String listing) {
  if (listing.isEmpty) {
    return const {};
  }
  if (!listing.endsWith('\x00')) {
    return null;
  }
  final List<String> paths = listing
      .substring(0, listing.length - 1)
      .split('\x00');
  return paths.contains('')
      ? null
      : {for (final String path in paths) .listed(path)};
}
