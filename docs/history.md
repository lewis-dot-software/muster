---
type: knowledge
aliases: History, Muster.history, commits, parents, touching, changed, rev-list, diff-tree, HistoryRead, RepoPath
---

# History

A history is a git codebase's commits as its clone holds them, read by muster, so a test that walks a codebase's past runs no git of its own. Its git runs as every load's does, so a variable a hook exports never points it at another repo, and it never asks anything ([environment](environment.md)).

## Opening one

`Loaded.muster` opens the history of any git codebase the load's manifests name, by its `CodebaseName`. `muster.history(name)` returns a `HistoryOutcome`:

| Case | Means |
|---|---|
| `HistoryOpened` | The history, `history`, a `History` read from the codebase's clone, which holds its pin |
| `HistoryNotNamed` | No codebase of the load bears `name` |
| `HistoryNotGit` | The codebase `name` is hosted, so it has no history |
| `HistoryFailed` | The clone could not be brought to the pin, for `failure`, an `ActFailure` |

The clone is cloned or fetched where it lacks the pin, so a history opens whatever the codebase's own outcome was. Another load or scratch acting on the clone is waited on, never acted beside. A read then takes no claim, since it names its commits by full hash and never by a ref, and a fetch moves refs and adds objects alone.

## Reading one

Each read returns a `HistoryRead`, `Read` carrying its `value`, or `ReadFailed` carrying `failure`, an `ActFailure`: git failing, as it does on a commit the clone lacks, or writing what muster cannot read.

### Commits

`history.commits(count: count)` gives the pin and each commit it descends from, the pin first and none before a commit that descends from it, and the first `count` alone where one is given.

### Commits touching paths

`history.touching(paths, count: count)` gives, of those commits, the ones that touch any of `paths`, as `git log` of the paths lists them:

- A commit whose files under them differ from its parent's.
- A merge whose files under them differ from every parent's.
- Past a merge that matches a parent there, that parent's line alone.

It gives none where `paths` is empty.

### Parents

`history.parents(commit)` gives the parents of `commit`, a merge's first parent first and none for a root commit.

### Paths changed

`history.changed(before, after)` gives every path whose file differs between the trees of the two commits: added, removed, or changed in mode or contents, a renamed file as both its paths.

### Paths

A path is a `RepoPath`, from the repo's top in `/` separators, which `RepoPath.parse` makes from text and gives null for one a `RepoRoot` would refuse, and `RepoPath.of(root)` makes from a codebase's root. `.` names the top, so `touching({RepoPath.of(RepoRoot.top)})` gives every commit that changes a file. A path names itself and every path under it, and a glob's character in it is read as written.

`parents` and `changed` take any `Commit` the clone holds, the ones `commits` lists among them. A count below zero is a bug, and throws.
