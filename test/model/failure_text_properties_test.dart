import 'package:grit/grit.dart';
import 'package:muster/muster.dart';
import 'package:muster/src/model/command_text.dart';
import 'package:muster/src/model/kept_lock_path.dart';
import 'package:muster/src/model/on_one_line.dart';
import 'package:test/test.dart';

import '../support/loads.dart';
import '../support/outcome_case.dart';

/// Every control character but a tab, and Unicode's line breaks beyond them.
final RegExp _controlButTab = .new(
  r'[\x00-\x08\x0a-\x1f\x7f-\x9f\u2028\u2029]',
);

/// Text a failure carries, line breaks, Unicode's among them, and other
/// control characters among it.
final Gen<String> _text = .string(
  alphabet: .of('ab /:.\n\r\t\x00\x07\x1b\x7f\x85\x9f\u2028\u2029'),
);

/// A failure of each [OutcomeCase] but [OutcomeCase.fetched], every
/// command, output, path, reason, URL and lock it carries drawn.
final Gen<FetchFailure> _failure = .build((Draw draw) {
  final OutcomeCase outcome = draw(
    .element([
      for (final OutcomeCase outcome in OutcomeCase.values)
        if (outcome != .fetched) outcome,
    ]),
  );
  return switch (outcome) {
    .fetched => throw StateError('no failure is fetched'),
    .unlocked => Unlocked(
      listedKeptLock(
        locksBeside('/consumer/${draw(_text)}/muster.yaml'),
        'a${draw(_text)}.lock',
      )!,
    ),
    .commandFailed => CommandFailed(
      (
        executable: draw(.element(Executable.values)),
        arguments: draw(.list(_text, maxLength: 3)),
      ),
      draw(.integer(min: -255, max: 255)),
      draw(_text),
      draw(_text),
    ),
    .unstartable => Unstartable(draw(.element(Executable.values))),
    .storeFailed => StoreFailed(draw(_text), draw(_text)),
    .pinMissing => PinMissing(
      .parse('/srv/${draw(_text).replaceAll(_controlButTab, '')}')!,
      .parse('ab' * 20)!,
    ),
  };
});

/// What [failure]'s line names, each as it reads on one line: a command,
/// its exit code and each stream it wrote more than white space to, an
/// executable, a path and a reason, a URL and a commit, or a kept lock.
List<String> _named(FetchFailure failure) => switch (failure) {
  CommandFailed(
    :final command,
    :final int exitCode,
    :final String stdout,
    :final String stderr,
  ) =>
    [
      '${onOneLine(commandText(command))} exited $exitCode',
      for (final String output in [stdout, stderr])
        if (output.trim().isNotEmpty) onOneLine(output.trimRight()),
    ],
  Unstartable(:final executable) => [executable.name],
  StoreFailed(:final String path, :final String reason) => [
    onOneLine(path),
    onOneLine(reason),
  ],
  PinMissing(:final url, :final commit) => [url.url, commit.hash],
  Unlocked(:final lock) => [onOneLine(lock.path)],
};

void main() {
  property('LOA-21: Every `FetchFailure` reads as one line holding no control '
      'character but a tab, naming its command, exit code and output and each '
      'path, reason, URL, commit and lock it carries, whatever they hold.', (
    Draw draw,
  ) {
    final FetchFailure failure = draw(_failure, label: 'failure');
    final String line = '$failure';
    expect(line, isNot(contains(_controlButTab)));
    for (final String named in _named(failure)) {
      expect(line, contains(named));
    }
  });
}
