import 'dart:convert';
import 'dart:io';

/// An event of `dart test`'s JSON reporter, by its type.
enum ReportedEvent {
  /// A test's failure, its message under `error`.
  error('error'),

  /// A test's print, its text under `message`.
  print('message');

  const ReportedEvent(this.field);

  /// The key the event's text sits under.
  final String field;
}

/// The text of each [event] a `dart test --reporter json` [run] reported,
/// in order.
List<String> reported(ProcessResult run, ReportedEvent event) => [
  for (final String line in LineSplitter.split(run.stdout as String))
    if (jsonDecode(line) case final Map<String, Object?> json
        when json['type'] == event.name)
      json[event.field]! as String,
];
