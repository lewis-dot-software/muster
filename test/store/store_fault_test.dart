import 'package:muster/src/model/commit.dart';
import 'package:muster/src/model/fetch_outcome.dart';
import 'package:muster/src/model/kept_lock_path.dart';
import 'package:muster/src/model/locks_directory.dart';
import 'package:muster/src/store/store_fault.dart';
import 'package:test/test.dart';

void main() {
  test('a fault of a failed command says the command, its exit code and '
      'what it wrote', () {
    expect(
      '${const StoreFault(CommandFailed((executable: .flutter, arguments: ['pub', 'get']), 66, 'out\n', 'Permission denied\n'))}',
      'StoreFault: CommandFailed: flutter pub get exited 66\n'
          'out\n'
          'Permission denied',
    );
  });

  test('a fault of a failed command that wrote nothing says the command and '
      'its exit code alone', () {
    expect(
      '${const StoreFault(CommandFailed((executable: .git, arguments: ['fetch']), 128, ' \n', ''))}',
      'StoreFault: CommandFailed: git fetch exited 128',
    );
  });

  test('a fault of each other failure says its kind and what it failed '
      'on', () {
    final Commit commit = .parse('a' * 40)!;
    final LocksDirectory locks = .beside(.parse('/m/muster.yaml', .posix)!);
    expect(
      [
        const StoreFault(Unstartable(.dart)),
        const StoreFault(StoreFailed('/cache/x', 'Permission denied')),
        StoreFault(PinMissing(.parse('https://example.com/r.git')!, commit)),
        StoreFault(Unlocked(listedKeptLock(locks, 'app-1.lock')!)),
      ].map((StoreFault fault) => '$fault'),
      [
        'StoreFault: Unstartable: dart',
        'StoreFault: StoreFailed: /cache/x: Permission denied',
        'StoreFault: PinMissing: ${'a' * 40}',
        'StoreFault: Unlocked: /m/muster_locks/app-1.lock',
      ],
    );
  });
}
