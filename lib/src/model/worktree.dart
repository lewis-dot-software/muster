import 'commit.dart';
import 'content_hash.dart';

/// What git reads of a checkout: the commit its [head] stands at, and the
/// hash of its tracked files' [edits] from it, in the index or on disk,
/// null where none has changed.
typedef Worktree = ({Commit head, ContentHash? edits});
