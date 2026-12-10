/// Brings the real codebases a tool tests against to their pins, resolved,
/// so a tool's `dart test` loads them with no setup.
///
/// A consumer names its codebases in a `muster.yaml` at its root, each by its
/// git URL, its commit and its root inside the repo, or by a package on
/// pub.dev at its version, each with the toolchain that resolves it, and
/// further manifests by `MUSTER_MANIFESTS`.
///
/// [Muster.load] clones each URL once into a cache every consumer on the
/// machine shares, checks each git codebase out and unpacks each hosted one
/// under the consumer's `.dart_tool/muster/`, and resolves each on its lock:
/// the `pubspec.lock` its commit holds, unless its manifest sets that aside,
/// or else a kept lock beside its manifest, which `dart run muster lock`
/// writes. It gives [Refused] where
/// the load cannot start, and else [Loaded] with each codebase's
/// [FetchOutcome], every failure among them a value, beside each codebase's
/// [ManifestEntry] in [Loaded.codebases], its toolchain among it.
///
/// [Loaded.muster] gives a consumer that must move a git codebase off its
/// pin a [Scratch], a worktree of its own to move, in a temporary directory,
/// its package resolved by the codebase's toolchain at each [Scratch.move],
/// on each commit's own lock or, where its [ScratchLock] says so, on the
/// lock its checkout resolves on. [Muster.history] gives it a git codebase's
/// [History] instead, read from its clone with git run as the load runs it:
/// the commits up to its pin, a commit's parents, the commits that touch
/// given paths, and the paths two commits differ in.
///
/// [LoadInTest] gives a test a codebase's package from a [Load], or a
/// scratch of one disposed of when the test ends, the test failing on every
/// other outcome.
library;

export 'src/load/history.dart' show History;
export 'src/load/history_outcome.dart'
    show
        HistoryOutcome,
        HistoryOpened,
        HistoryNotNamed,
        HistoryNotGit,
        HistoryFailed;
export 'src/load/load.dart' show Load, Loaded, Refused;
export 'src/load/load_in_test.dart' show LoadInTest;
export 'src/load/muster.dart' show Muster;
export 'src/load/scratch.dart' show Scratch;
export 'src/load/scratch_outcome.dart'
    show ScratchOutcome, Scratched, NotNamed, NotGit, ScratchFailed;
export 'src/model/codebase.dart' show Codebase, Git, Hosted;
export 'src/model/codebase_name.dart' show CodebaseName;
export 'src/model/command.dart' show Command;
export 'src/model/consumer_root.dart' show ConsumerRoot;
export 'src/model/disposal.dart' show Disposal, Disposed, DisposalFailed;
export 'src/model/commit.dart' show Commit;
export 'src/model/example.dart'
    show Example, NoExample, ExampleResolved, ExampleUnresolved;
export 'src/model/executable.dart' show Executable;
export 'src/model/fetch_outcome.dart'
    show
        FetchOutcome,
        Fetched,
        FetchFailure,
        ActFailure,
        CommandFailed,
        Unstartable,
        StoreFailed,
        PinMissing,
        Unlocked;
export 'src/model/git_codebase.dart' show GitCodebase;
export 'src/model/git_lock.dart' show GitLock;
export 'src/model/git_url.dart' show GitUrl;
export 'src/model/history_read.dart' show HistoryRead, Read, ReadFailed;
export 'src/model/hosted_codebase.dart' show HostedCodebase;
export 'src/model/kept_lock_path.dart' show KeptLockPath;
export 'src/model/key_path.dart' show KeyPath;
export 'src/model/load_refusal.dart'
    show
        LoadRefusal,
        NoManifest,
        NotManifestName,
        ManifestMissing,
        ManifestUnreadable,
        ManifestInvalid,
        CodebaseNamedTwice,
        NoWorkingDirectory,
        NoCache,
        NoClaim;
export 'src/model/lock_path.dart' show LockPath;
export 'src/model/manifest_entry.dart' show ManifestEntry;
export 'src/model/manifest_path.dart' show ManifestPath;
export 'src/model/move.dart'
    show Move, Moved, NoPackage, Unresolved, HostFailed, MoveFailed;
export 'src/model/os.dart' show Os;
export 'src/model/outside_path.dart' show OutsidePath;
export 'src/model/package_config_path.dart' show PackageConfigPath;
export 'src/model/package_name.dart' show PackageName;
export 'src/model/manifest_refusal.dart'
    show
        ManifestRefusal,
        NotYaml,
        UnknownKey,
        MissingKey,
        MissingKind,
        BadValue;
export 'src/model/package_path.dart' show PackagePath;
export 'src/model/package_version.dart' show PackageVersion;
export 'src/model/pub_cache_holding.dart'
    show PubCacheHolding, Held, Unclaimable, HoldFailed;
export 'src/model/pubspec_overrides_path.dart' show PubspecOverridesPath;
export 'src/model/pubspec_path.dart' show PubspecPath;
export 'src/model/repo_path.dart' show RepoPath;
export 'src/model/repo_root.dart' show RepoRoot;
export 'src/model/resolution.dart' show Resolution;
export 'src/model/scratch_lock.dart' show ScratchLock;
export 'src/model/sdk_version.dart' show SdkVersion;
export 'src/model/toolchain.dart' show Toolchain;
export 'src/model/wanted.dart' show Wanted;
export 'src/model/written.dart'
    show Written, WrittenText, WrittenList, WrittenMapping, WrittenNothing;
