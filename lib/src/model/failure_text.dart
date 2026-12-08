import 'command.dart';
import 'command_text.dart';
import 'fetch_outcome.dart';
import 'on_one_line.dart';

/// Why a codebase could not be brought to its pin, in one line for a person
/// to act on: a command with its exit code and each stream it wrote more
/// than white space to, an executable that could not start, a file act's
/// path and the system's reason, a fetch's URL and the commit it did not
/// bring, or a kept lock that is not there and what to run to write it. Any
/// text in it holding a control character but a tab, or a line break, is
/// quoted with each escaped.
String failureText(FetchFailure failure) => switch (failure) {
  CommandFailed(
    :final Command command,
    :final int exitCode,
    :final String stdout,
    :final String stderr,
  ) =>
    '${onOneLine(commandText(command))} exited $exitCode'
        '${_stream('stdout', stdout)}${_stream('stderr', stderr)}',
  Unstartable(:final executable) => '${executable.name} could not start',
  StoreFailed(:final String path, :final String reason) =>
    '${onOneLine(path)}: ${onOneLine(reason)}',
  PinMissing(:final url, :final commit) =>
    '${url.url}: its fetch did not bring ${commit.hash}',
  Unlocked(:final lock) =>
    'no kept lock at ${onOneLine(lock.path)}: run muster lock on the manifest '
        'that names this codebase',
};

/// What a command wrote to the stream [name], [output], trimmed at its end
/// and after a comma and its name, or nothing where it is white space alone.
String _stream(String name, String output) => switch (output.trimRight()) {
  '' => '',
  final String written => ', $name: ${onOneLine(written)}',
};
