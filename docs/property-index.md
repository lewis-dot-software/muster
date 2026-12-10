---
type: knowledge
aliases: properties, invariants, property tests, property numbers
---

# Property index

Every property the code holds, each by its number beside its property test. A section holds each part of the code, named as its `area/` label names it, and a property sits under the part whose code holds it, the ones a reader most needs first. A number is the part's code and the property's place in its section, `LOA-1` and on, so it says at a glance which part holds the property, and none is worn twice.

A property's test wears its number and its words as its title, a property listed as a lead clause and its bullets read as one sentence there, its lead clause then each bullet in order.

## CLI

### CLI-1: Fetch prints a row per codebase

`muster fetch`:

- Prints one row for each codebase in the load's order, holding:
  - Its name.
  - Its outcome.
  - And that outcome's own detail.
- Prints each failure's note to standard error in its row's order.
- Exits:
  - 0 when every outcome is `Fetched`.
  - 1 when any is not.
  - And 2 with the refusal's line alone when the load is refused.

Test: [test/cli/cli_properties_test.dart](../test/cli/cli_properties_test.dart)

### CLI-2: Every row is three cells on one line

Every row `muster fetch` and `muster lock` print holds its header's three cells, each one line with no control character that reads back as the text it stands for, whatever any of these carries:

- A URL.
- A path.
- Or a command.

Test: [test/cli/cli_properties_test.dart](../test/cli/cli_properties_test.dart)

## Load

### LOA-1: A codebase's failure is its outcome

Of every failure a codebase meets, git or hosted:

- It comes back as its own outcome other than `Fetched`.
- Every other codebase still gets its own.
- None throws out of `Loader.load`.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### LOA-2: One outcome per codebase, in order

A load naming git and hosted codebases gives one outcome per codebase, fetched or failed, in the manifests' order, the root's `muster.yaml` first where one is read and the rest as listed or named, whatever its kind.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### LOA-3: A second load changes nothing

A load of git codebases right after another load:

- Hands out the same:
  - Packages.
  - Examples.
  - And SDK versions.
- Writes no file.
- Runs nothing but:
  - Its SDK version reads.
  - Its git statuses.
  - And a git diff against `HEAD` in each checkout whose status shows a change.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### LOA-4: `Fetched` names its resolve's files

The lock and the package config a `Fetched` names, the example's among them, are the ones its codebase's resolve wrote, git or hosted, whatever its resolution.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### LOA-5: A deleted checkout or clone comes back

Each of these deleted by hand comes back at its path and its pin on the next load:

- A checkout.
- The whole of `.dart_tool/muster/`.
- Or a clone.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### LOA-6: A refused load leaves no trace

A load refused:

- By its manifests, or for want of any of these:
  - A cache.
  - A claim.
  - Or a working directory.
- Refuses for that fault.
- Starts no process.
- Writes no file.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### LOA-7: A scratch moves apart from every checkout

A scratch worktree:

- Moves to any commit of its URL's, fetching one its clone lacks.
- Touches no consumer's checkout.
- Is gone with its clone's record of it once disposed of.
- Gives `Disposed` on a second disposal too.

Test: [test/load/scratch_properties_test.dart](../test/load/scratch_properties_test.dart)

### LOA-8: A failed scratch is an outcome

A scratch that cannot be made:

- Comes back as `NotNamed`, starting no process, or as `ScratchFailed` for the act that failed.
- Leaves no directory behind.
- Never throws.

Test: [test/load/scratch_properties_test.dart](../test/load/scratch_properties_test.dart)

### LOA-9: Every type the library names is exported

Every type a public member of the library names is exported by `lib/muster.dart`.

Test: [test/surface_test.dart](../test/surface_test.dart)

### LOA-10: A refusal reads as one line

Every `LoadRefusal` reads as one line holding no control character but a tab, whatever its paths and reasons hold, and so does the refusal of a load of any manifest at any path.

Test: [test/load/refusal_properties_test.dart](../test/load/refusal_properties_test.dart)

### LOA-11: Each SDK version is read once

Of each toolchain's SDK version:

- A load reads it once where any codebase, git or hosted, names it, and never otherwise.
- Each codebase the load resolves carries it.
- Each codebase of a failed read fails with it.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### LOA-12: A hosted scratch is `NotGit`

A scratch asked of a hosted codebase gives `NotGit` and starts no process.

Test: [test/load/scratch_properties_test.dart](../test/load/scratch_properties_test.dart)

### LOA-13: `NoCache` names its system's variables

The `NoCache` text names exactly the variables its system weighs, each of which alone names a cache there, and no other variable does.

Test: [test/load/refusal_properties_test.dart](../test/load/refusal_properties_test.dart)

### LOA-14: A scratch is made whatever the load gave

A scratch is made at its pin, holding the pin's files, whatever its codebase's load gave and whether its clone was deleted since.

Test: [test/load/scratch_properties_test.dart](../test/load/scratch_properties_test.dart)

### LOA-15: A move off every ref is `PinMissing`

A move to a commit on none of its URL's branches or tags:

- Gives `MoveFailed` for `PinMissing`, naming that commit.
- Leaves the scratch at the commit it was at.
- Touches no checkout.

Test: [test/load/scratch_properties_test.dart](../test/load/scratch_properties_test.dart)

### LOA-16: A scratch waits on a load's clone claim

Each of these waits on a load's claim on its clone, in an isolate or a process of its own, running no command until the load lets it go:

- A scratch's make.
- Its move.
- And its disposal.

Test: [test/load/scratch_properties_test.dart](../test/load/scratch_properties_test.dart)

### LOA-17: A failed scratch that cannot be removed stays

A `ScratchFailed` whose directory cannot be removed:

- Leaves that directory in the temporary directory.
- Carries the failure of the act that failed.
- Throws nothing.

Test: [test/load/scratch_properties_test.dart](../test/load/scratch_properties_test.dart)

### LOA-18: A load hands back each codebase's entry

A load hands back each codebase's entry as its manifest names it, beside the manifest that names it, keyed and ordered as its outcome, whatever its kind, where its fetch fails.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### LOA-19: A moved scratch is resolved, or says why

A scratch moved to a commit of its URL's stands at that commit and comes back:

- `Moved`, its package resolved, where the commit holds a package that resolves.
- `NoPackage`, nothing resolved, where the commit holds no `pubspec.yaml` at its codebase's root.
- Or `Unresolved` for its toolchain's failure, nothing resolved, where the commit's own packages do not resolve.

Test: [test/load/move_properties_test.dart](../test/load/move_properties_test.dart)

### LOA-20: A scratch on its checkout's lock stays on it

A scratch made on its checkout's lock resolves on that lock, by one resolve at each move: at its pin it holds the `pubspec.lock` its checkout holds, and at each commit it moves to it pins each hosted package at that lock's version where the commit's constraints allow it, and else at the newest they allow.

Test: [test/load/scratch_lock_properties_test.dart](../test/load/scratch_lock_properties_test.dart)

### LOA-21: A failure reads as one line

Every `FetchFailure` reads as one line holding no control character but a tab, naming its command, exit code and output and each path, reason, URL, commit and lock it carries, whatever they hold.

Test: [test/model/failure_text_properties_test.dart](../test/model/failure_text_properties_test.dart)

### LOA-22: A history reads as its repo was made

A git codebase's history reads as its repo was made:

- Its commits are its pin and each commit the pin descends from, each once, the pin first and each before its parents, and the first count of them where one is given.
- Each such commit's parents are those it was made with, in order.
- The paths two such commits differ in are those whose file one holds and the other lacks or holds otherwise.
- And where no commit is a merge, the commits touching paths are those whose files under any of them differ from their parent's, newest first.

Test: [test/load/history_properties_test.dart](../test/load/history_properties_test.dart)

## Manifest

### MAN-1: A lock writes what is lacking, then nothing

`muster lock`:

- Writes a kept lock for each package that needs one and has none.
- Leaves every existing lock untouched.
- Removes every lock and partial its manifest no longer names, so a second run changes nothing.

Test: [test/load/lock_properties_test.dart](../test/load/lock_properties_test.dart)

### MAN-2: A git package takes its commit's lock first

The lock chosen for each package a git codebase resolves, its `root` and an `example/` with a pubspec of its own, is:

- The `pubspec.lock` its commit holds there, where its `lock` is `commit`.
- Else its kept lock.
- And with neither, the first such package, the root's before the example's, is the one lacking.

Test: [test/model/choose_properties_test.dart](../test/model/choose_properties_test.dart)

### MAN-3: Each package resolves on its own kept lock

A package and its example each resolve on their own kept lock, never the lock pub serves, and a lock that is missing gives `Unlocked`, naming the first missing, the root's before the example's.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### MAN-4: A git lock key moves on resolve values alone

Of two git codebases:

- They share a kept lock's key exactly when they agree on:
  - URL as written.
  - Commit.
  - `root`.
  - And toolchain.
- And none of these moves the key:
  - A rename.
  - A `root` spelt another way.
  - Its `lock`.
  - The keys' order.
  - Or the codebases beside it.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-5: A hosted lock key moves on resolve values alone

Two hosted codebases' kept locks share a key exactly when these are the same, and never share one with a git codebase:

- Their package.
- Their version.
- Their resolution.
- And their toolchain.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-6: A hosted lock lets the load fetch

`muster lock` writes the kept locks a hosted package and its example lack, leaving those that stand, and a load after it gives `Fetched`.

Test: [test/load/lock_properties_test.dart](../test/load/lock_properties_test.dart)

### MAN-7: Codebases come back in order, each name once

A parse gives the codebases back in the manifests' order, each under its own name, and the first name met twice across them refuses, naming it and the manifests it is met in.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-8: A bad git value refuses at its path

A value its key cannot take refuses the load, naming that key's path:

- A git URL that is empty or opens on `-`.
- A commit that is not a full hash.
- A toolchain that is not `dart` or `flutter`.
- A `root` that is empty, leaves its repo or holds a `\`.
- Or a codebase name that is not `[a-z][a-z0-9_]*`.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-9: A bad hosted value refuses at its path

A hosted codebase's `hosted` is a pub package name and its `version` a version pub reads, and any other text refuses the load, naming its key's path.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-10: A missing required key refuses at its path

A codebase missing one of these refuses the load, naming that key's path:

- A git codebase's `git`.
- Its `commit`.
- Its `toolchain`.
- A hosted one's `hosted`.
- Its `version`.
- Or its `toolchain`.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-11: A codebase of both kinds or neither refuses

A codebase holding no key of either kind refuses the load, naming the codebase's path, and one holding keys of both refuses at the first key of the kind its first kind's key does not name.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-12: An unknown key refuses at its path

A key muster does not know, at the top or in a codebase, refuses the load, naming that key's path from the top.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-13: A resolution left out is `alone`

A `resolution` left out reads as `alone`, and any value but `alone` or `as-dependency` refuses, naming its key's path.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-14: A broken named manifest refuses

A named manifest refuses the load, naming the file and why, and for its text where the read stopped, where it is one of these:

- Missing.
- Unreadable.
- Not UTF-8.
- Or not YAML.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### MAN-15: No manifest refuses, naming the root

A load with no manifest at all refuses, naming its root: no `muster.yaml` at the root and nothing in `MUSTER_MANIFESTS`.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### MAN-16: A name needs a stem before `.yaml`

A manifest whose file name does not end `.yaml` after a stem of its own refuses the load.

Test: [test/load/load_properties_test.dart](../test/load/load_properties_test.dart)

### MAN-17: A line break in a URL or root refuses

A git URL or a `root` holding a character that breaks a line refuses the load, naming its key's path.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-18: Unnamed locks and partials are chosen for removal

Of the files a locks directory lists, every kept lock and partial no codebase names is chosen for removal, in their file names' order, and nothing else is.

Test: [test/model/lock_choices_test.dart](../test/model/lock_choices_test.dart)

### MAN-19: Key paths are the same when their keys are

Two key paths are the same exactly when their keys are, whatever a key holds, among them an empty key and ones holding:

- A dot.
- A quote.
- Or a character that breaks a line.

Test: [test/model/key_path_properties_test.dart](../test/model/key_path_properties_test.dart)

### MAN-20: A warned directive changes nothing

A directive the YAML reader warns of, opening a manifest, leaves its parse as it stands without one, and prints nothing.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-21: A bare manifest parses as its quoted twin

A manifest written with its keys and values bare parses as its quoted twin, among them a hash of digits alone, and a name or a root YAML reads as any of these:

- A null.
- A bool.
- Or a number.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-22: A refusal writes back what the manifest wrote

A refused value's `written` is what the manifest wrote in its place:

- A plain value as its text with its quotes.
- A list.
- A mapping.
- Or nothing.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-23: The first fault the parse weighs refuses

Of several faults in a manifest, the one refused is the first the parse weighs, in this order:

- An unknown key at the top.
- Then each codebase in the text's order, by its name.
- Then the first key in the text's order it does not know.
- Then its want of a kind.
- Then its kind's keys, in one of these orders:
  - A git codebase's:
    - `git`.
    - `commit`.
    - `root`.
    - `lock`.
    - And `toolchain`.
  - Or a hosted codebase's:
    - `hosted`.
    - `version`.
    - `resolution`.
    - And `toolchain`.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-24: A name met twice names both manifests

A name met in two of a load's manifests refuses the load:

- Whether each manifest is:
  - Named.
  - At the root.
  - Or listed.
- Where one manifest is given twice.
- And naming:
  - It.
  - The manifest it is first met in.
  - And the one it is met in again.

Test: [test/load/named_twice_properties_test.dart](../test/load/named_twice_properties_test.dart)

### MAN-25: A git checkout holds its chosen lock

A git checkout holds the lock chosen for each package it resolves as its `pubspec.lock`, its commit's before its kept lock where its `lock` is `commit`, and its kept lock alone where it is `kept`, its `root` and its `example/` alike.

Test: [test/store/placed_lock_properties_test.dart](../test/store/placed_lock_properties_test.dart)

### MAN-26: An anchor or a tag leaves a parse as it stands

A manifest whose keys and values each open on any of these parses as it does without them:

- An anchor.
- The tag of the type YAML reads them as.
- Or both, in either order.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

### MAN-27: A lock left out is `commit`

A git codebase's `lock` left out reads as `commit`, and any value but `commit` or `kept` refuses, naming its key's path.

Test: [test/model/manifest_properties_test.dart](../test/model/manifest_properties_test.dart)

## Store

### STO-1: Two loads never act on one clone or checkout together

Two loads at once, as isolates of one process or as separate processes, never act on one clone or checkout together, git or hosted, and the second:

- Waits.
- Uses the first's clone with no clone or fetch of its own.
- Hands out the first's checkout untouched where they share one.

Test: [test/load/concurrency_properties_test.dart](../test/load/concurrency_properties_test.dart)

### STO-2: A git checkout stands only as stamped

A git checkout stands exactly when each of these holds, and does not stand where any one is off:

- Its stamp matches each of these:
  - The codebase's values.
  - The lock each package holds.
  - A kept lock's source beside its manifest.
  - The edits its tracked files hold.
  - And the SDK version on PATH.
- The package it hands out is there.
- `HEAD` is the pin.
- And each `package_config.json` is the one it was stamped with.

Test: [test/model/stands_properties_test.dart](../test/model/stands_properties_test.dart)

### STO-3: A hosted checkout stands only as stamped

A hosted checkout stands exactly when each of these holds, whatever a worktree or a package the stamp does not name shows and whether its example was left unresolved, and does not stand where any one is off:

- Its stamp matches the codebase's values and the SDK version on PATH.
- The package it hands out is there.
- Each package holds the lock and the `package_config.json` it was stamped with.
- And its kept lock beside its manifest is the one it resolved on.

Test: [test/model/stands_properties_test.dart](../test/model/stands_properties_test.dart)

### STO-4: A checkout made again holds the pin's files alone

A checkout made again holds exactly the pin's tracked files, whatever stood in its place: every edit is reverted and every file the pin lacks is removed.

Test: [test/store/checkout_properties_test.dart](../test/store/checkout_properties_test.dart)

### STO-5: A changed hosted checkout is unpacked afresh

A hosted checkout is unpacked afresh, and then stands, where any of these holds:

- Its stamp is gone or differs.
- Any of these is not the one stamped:
  - Its lock.
  - Its kept lock.
  - Or its `package_config.json`.
- Or its package has lost its pubspec.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-6: A fresh hosted checkout holds what pub serves

A hosted checkout made afresh holds every file pub serves for the package at its version, unchanged but for the `pubspec.lock` of a package that resolves in place, which its resolve replaces with its kept lock, and nothing beside them but what these write:

- The resolve.
- The package around it.
- And each package's `pubspec_overrides.yaml`.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-7: A dead or failed load's claim never blocks the next

Of a claim held by a load that crashed, which never released it, or that failed, which released it as the failure unwound:

- It never blocks a later load.
- That load hands out the checkout made whole.
- That load leaves no temporary clone.

Test: [test/load/concurrency_properties_test.dart](../test/load/concurrency_properties_test.dart)

### STO-8: A standing checkout keeps what a tool wrote

A standing checkout keeps everything a tool wrote beside its tracked files, ignored or untracked, and is handed out with nothing run but its survey.

Test: [test/store/checkout_properties_test.dart](../test/store/checkout_properties_test.dart)

### STO-9: A standing hosted checkout is handed out untouched

A second checkout of a hosted codebase hands the first out untouched, starting no process but its SDK's version read.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-10: A pin off the default branch is still reached

A pin reachable only from a branch or tag that isn't the default branch is still reached.

Test: [test/store/cache_properties_test.dart](../test/store/cache_properties_test.dart)

### STO-11: Resolution decides the dev dependencies

A hosted package resolved `alone` resolves with its dev dependencies, and one resolved `as-dependency` without them.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-12: An example is left unresolved only for a leaving path

A hosted package's example is left unresolved exactly when its pubspec path-depends outside the package on a package muster does not override to the package's own path, and `Fetched` names the first such dependency and its path as the pubspec writes it.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-13: Any other example failure fails its codebase

A hosted example that fails to resolve for any other reason fails its codebase, by `muster lock` and by a checkout alike, never `Fetched`.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-14: A leaving path is read as pub reads it

A hosted example is left unresolved exactly where a path dependency of it, read as pub reads it, leaves the package, and a pubspec or served overrides that pub would refuse fails its codebase.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-15: A clone holding the pin is never fetched

A clone that already holds the pin's commit is never fetched.

Test: [test/store/cache_properties_test.dart](../test/store/cache_properties_test.dart)

### STO-16: A dependency back on an `as-dependency` package takes the package itself

A package resolved `as-dependency` resolves where a dependency of it, direct or through others, depends back on it from the host it is served from, whatever its constraint, and that dependency takes the package itself.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-17: `alone` drops the overrides a package publishes

A hosted package resolved `alone` resolves with none of the `dependency_overrides` its pubspec publishes.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-18: A stamp reads back as written

A stamp written and then read gives back the values it was written from.

Test: [test/model/stamp_properties_test.dart](../test/model/stamp_properties_test.dart)

### STO-19: The cache follows its chain on either system

The cache is:

- `MUSTER_CACHE` on either system where it is set.
- Else on Windows `muster` under `LOCALAPPDATA`.
- Elsewhere `muster` under `XDG_CACHE_HOME` where that is an absolute path, else `.cache/muster` under `HOME`.
- None where none of those stands, a variable set empty counting as unset and nothing else set moving it.

Test: [test/model/cache_directory_test.dart](../test/model/cache_directory_test.dart)

### STO-20: A hosted checkout starts no git

A hosted codebase's lock and checkout:

- Take no clone's claim.
- Start no git.
- Make no cache.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-21: A clone sweeps every unheld temporary clone

A clone:

- Removes every temporary clone in the cache whose claim no other hold has.
- Leaves every one whose claim is held, never waiting on it.
- Leaves every entry that is no temporary clone.

Test: [test/store/cache_properties_test.dart](../test/store/cache_properties_test.dart)

### STO-22: Codebases share a clone exactly when URLs match

Two codebases share a clone exactly when their URLs are the same string.

Test: [test/model/clone_path_test.dart](../test/model/clone_path_test.dart)

### STO-23: A clone is cloned, fetched once or used as it stands

Each of these holds of a clone:

- One that is missing is cloned.
- One that lacks the pin's commit is fetched once.
- One that holds it is neither cloned nor fetched.
- And one that still lacks it after its fetch is `PinMissing`.

Test: [test/model/step_properties_test.dart](../test/model/step_properties_test.dart)

### STO-24: Only a worktree of its clone is moved

A checkout that is a worktree of its URL's clone is moved to its pin, and any other is removed and added afresh.

Test: [test/model/step_properties_test.dart](../test/model/step_properties_test.dart)

### STO-25: A temporary clone reads back as its clone

A temporary clone's name is read back as the clone it is made for, whatever letters and digits its token holds.

Test: [test/model/clone_path_test.dart](../test/model/clone_path_test.dart)

### STO-26: Only `macos` and `linux` name a kernel

Of the systems:

- `macos` names Darwin's kernel.
- `linux` names Linux's.
- And no other system names one.

Test: [test/store/locker_test.dart](../test/store/locker_test.dart)

### STO-27: Loads over several codebases never wait on each other

Two loads at once over several codebases, git and hosted, sharing a root or a clone alone, each in an order of its own, never wait on each other, and each gives every codebase `Fetched`.

Test: [test/load/concurrency_properties_test.dart](../test/load/concurrency_properties_test.dart)

### STO-28: A standing hosted checkout keeps what a tool wrote

A standing hosted checkout keeps every file a tool wrote in it beside the files pub serves and the resolve's, and is handed out with nothing run but its SDK's version read.

Test: [test/store/hosted_properties_test.dart](../test/store/hosted_properties_test.dart)

### STO-29: A failed make leaves no stamp

A make cut short or failed, git or hosted, leaves no stamp once it has touched the checkout, even one an earlier make wrote, and the stamp as it stood before then, so the next load makes the checkout again.

Test: [test/load/concurrency_properties_test.dart](../test/load/concurrency_properties_test.dart)

### STO-30: Any stamp bytes never fail a checkout

Any bytes in a stamp file read as a stamp or as none, and never fail a checkout, which then stands.

Test: [test/store/checkout_properties_test.dart](../test/store/checkout_properties_test.dart)

### STO-31: A history's listing reads back, or as none

A history's listing:

- Reads back as git writes it, of commits a line each, of a commit's parents a line opening on the commit, and of paths each ended by a NUL.
- And reads as none where it holds a line or a parent that is no full hash, a line opening on another commit, or an empty path.

Test: [test/model/history_listing_properties_test.dart](../test/model/history_listing_properties_test.dart)

### STO-32: The pub cache follows pub's chain on either system

The pub cache is:

- `PUB_CACHE` on either system where it is set.
- Else on Windows `Pub\Cache` under `LOCALAPPDATA`.
- Elsewhere `.pub-cache` under `HOME`.
- None where the variable that decides is unset or set empty, and nothing else set moving it.

Test: [test/model/pub_cache_directory_test.dart](../test/model/pub_cache_directory_test.dart)
