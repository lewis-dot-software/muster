import 'dart:io';

import 'package:muster/muster.dart';
import 'package:test/test.dart';

void main() {
  test('every codebase muster.yaml names loads at its pin, resolved', () async {
    switch (await Muster.load()) {
      case Refused(:final LoadRefusal reason):
        fail('The load refused: $reason');
      case Loaded(:final Map<CodebaseName, FetchOutcome> outcomes):
        for (final MapEntry(key: CodebaseName name, value: FetchOutcome outcome)
            in outcomes.entries) {
          switch (outcome) {
            case Fetched(:final PackagePath package, :final SdkVersion sdk):
              // Hand package.path to the tool under test.
              expect(File(package.packageConfig.path).existsSync(), isTrue);
              print('${name.name} at ${package.path}, resolved by $sdk');
            case final FetchFailure failure:
              fail('${name.name}: $failure');
          }
        }
    }
  });
}
