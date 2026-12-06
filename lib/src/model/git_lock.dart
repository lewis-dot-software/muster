/// Which lock a git codebase's packages resolve on where its commit holds
/// one.
enum GitLock {
  /// The `pubspec.lock` its commit holds, else its kept lock.
  commit('commit'),

  /// Its kept lock, its commit's own set aside.
  kept('kept');

  const GitLock(this.word);

  /// The word a manifest writes for the lock.
  final String word;

  /// The lock [text] is the word of, or null where it is none.
  static GitLock? parse(String text) => _byWord[text];

  static final Map<String, GitLock> _byWord = {
    for (final GitLock lock in values) lock.word: lock,
  };
}
