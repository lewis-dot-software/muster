import '../model/command.dart';
import '../model/package_path.dart';
import 'ran.dart';
import 'runner.dart';

/// [command] run by [runner] in [package]'s directory, since Flutter's tool
/// writes its `build/` in the directory it runs in.
Future<Ran> runInPackage(Runner runner, Command command, PackagePath package) =>
    runner.run(command, workingDirectory: package.path);
