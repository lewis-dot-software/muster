import 'dart:convert';
import 'dart:io';

import '../model/command.dart';
import '../model/executable.dart';
import '../model/fetch_outcome.dart';
import '../model/os.dart';
import 'ran.dart';
import 'store_fault.dart';

/// Starts every process muster runs, each with the environment the runner was
/// made with, less and over the variables below.
///
/// No process asks anyone anything, but an ssh older than OpenSSH 8.4 where a
/// terminal stands: git's terminal prompt is off, unless the environment sets
/// `GIT_TERMINAL_PROMPT` itself, and no askpass program runs, git's or ssh's,
/// whatever the environment or git's configuration names. So where git or the
/// ssh it runs would ask for an HTTP URL's credentials, a key's passphrase or
/// whether to trust a host, it fails instead, and stored credentials, an
/// agent's keys and known hosts still serve.
///
/// Every process starts with none of the variables that point git at a repo
/// of its caller's, such as the `GIT_DIR` a hook exports, and keeps those
/// that carry its caller's configuration, as git itself does on moving to
/// another repo. So git acts on the repo muster names alone, and so does
/// each git a toolchain runs.
///
/// Each executable is found under its own name on `PATH` with no shell,
/// but `flutter` on Windows, which is found as `flutter.bat`. Windows finds a
/// name with no extension on `PATH` only as a `.exe`, and the Flutter SDK's
/// `flutter` there is a batch script, which Windows runs in `cmd`, so its
/// arguments, a path among them, are read by `cmd`'s rules.
///
/// Windows finds the name itself. On every other system the `PATH` is the
/// environment's own, read as a shell reads it, and the executable starts
/// by its path there: the first file some user may execute under that name
/// in a directory `PATH` lists, an empty entry and a relative one read from
/// the directory the process starts in, and none starts where the
/// environment holds no `PATH`.
class Runner {
  /// The runner that starts each process with [environment], less and over
  /// the variables the class names, on [_os].
  Runner(Map<String, String> environment, this._os)
    : _environment = .unmodifiable({
        'GIT_TERMINAL_PROMPT': '0',
        for (final MapEntry<String, String>(:key, :value)
            in environment.entries)
          if (!_gitRepoVariables.contains(key)) key: value,
        ..._noAskpass,
      });

  /// What every process starts with.
  final Map<String, String> _environment;

  final Os _os;

  /// Runs [command] to its exit, in [workingDirectory] where one is given
  /// and in the process's own where none is, and returns what it left where
  /// its exit code is one of [exits], its standard output decoded by
  /// [stdoutEncoding].
  ///
  /// Throws a [StoreFault] of [CommandFailed] where it exits with any other
  /// code, and of [Unstartable] where its executable cannot start.
  Future<Ran> run(
    Command command, {
    Set<int> exits = const {0},
    String? workingDirectory,
    Encoding stdoutEncoding = _output,
  }) async {
    final String? started = await _found(command.executable, workingDirectory);
    if (started == null) throw StoreFault(Unstartable(command.executable));
    final ProcessResult result;
    try {
      result = await Process.run(
        started,
        command.arguments,
        workingDirectory: workingDirectory,
        environment: _environment,
        includeParentEnvironment: false,
        stdoutEncoding: stdoutEncoding,
        stderrEncoding: _output,
      );
    } on ProcessException {
      throw StoreFault(Unstartable(command.executable));
    }
    final Ran ran = (
      exitCode: result.exitCode,
      stdout: result.stdout as String,
      stderr: result.stderr as String,
    );
    if (!exits.contains(ran.exitCode)) {
      throw StoreFault(
        CommandFailed(command, ran.exitCode, ran.stdout, ran.stderr),
      );
    }
    return ran;
  }

  /// What [executable] starts by in [workingDirectory], the process's own
  /// where it is null, or null where the environment's `PATH` holds none:
  /// its name on Windows, which finds it, and its path anywhere else.
  Future<String?> _found(
    Executable executable,
    String? workingDirectory,
  ) async {
    final String name = _started(executable);
    switch (_os) {
      case .windows:
        return name;
      case .posix:
        // Dart finds a bare name on its own process's `PATH` on macOS, and
        // on the started process's on Linux.
        final String? path = _environment['PATH'];
        if (path == null) return null;
        // A path holding a `/` is never looked up on `PATH`, so an entry
        // that names no directory still reads from the one the process
        // starts in.
        final String from = workingDirectory ?? '.';
        for (final String entry in path.split(_os.pathListSeparator)) {
          final String candidate = _os.paths.join(from, entry, name);
          final FileStat stat = await .stat(candidate);
          if (stat.type == .file && stat.mode & _anyExecute != 0) {
            return candidate;
          }
        }
        return null;
    }
  }

  /// The name [executable] starts by on [_os].
  String _started(Executable executable) => switch (executable) {
    .git || .dart => executable.name,
    .flutter => switch (_os) {
      .posix => 'flutter',
      .windows => 'flutter.bat',
    },
  };
}

/// The bits of a file's mode that let its owner, its group or anyone else
/// execute it.
const int _anyExecute = 0x49;

/// The variables that keep every askpass program from running, set over the
/// environment's own.
///
/// `GIT_ASKPASS` is empty, which git reads as no program, and which it heeds
/// before `core.askPass` and `SSH_ASKPASS`. `SSH_ASKPASS_REQUIRE` makes ssh
/// put every question to `SSH_ASKPASS` in place of the terminal, and `false`
/// answers none. OpenSSH heeds it from 8.4, and an older ssh still asks on
/// the terminal where one stands.
const Map<String, String> _noAskpass = {
  'GIT_ASKPASS': '',
  'SSH_ASKPASS': 'false',
  'SSH_ASKPASS_REQUIRE': 'force',
};

/// The variables that tell git which repo it is in: those
/// `git rev-parse --local-env-vars` lists, less `GIT_CONFIG_PARAMETERS` and
/// `GIT_CONFIG_COUNT`, which carry configuration and name no repo.
const Set<String> _gitRepoVariables = {
  'GIT_ALTERNATE_OBJECT_DIRECTORIES',
  'GIT_CONFIG',
  'GIT_OBJECT_DIRECTORY',
  'GIT_DIR',
  'GIT_WORK_TREE',
  'GIT_IMPLICIT_WORK_TREE',
  'GIT_GRAFT_FILE',
  'GIT_INDEX_FILE',
  'GIT_NO_REPLACE_OBJECTS',
  'GIT_REPLACE_REF_BASE',
  'GIT_PREFIX',
  'GIT_SHALLOW_FILE',
  'GIT_COMMON_DIR',
};

/// Output decoded as UTF-8, a byte that is none read as a replacement
/// character, since git writes paths and messages in whatever bytes they hold.
const Utf8Codec _output = .new(allowMalformed: true);
