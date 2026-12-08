import 'dart:io';

import 'package:muster/muster.dart';
import 'package:muster/src/store/runner.dart';

import 'loads.dart';
import 'origin.dart';
import 'packages.dart';

/// A load in [temp] of the codebase `app`, a package on a commit of an
/// origin made there, every process run by [runner].
Future<Load> appLoad(Directory temp, Runner runner) async {
  final Origin origin = await .make(temp, runner);
  final GitCodebase app = await branchedCodebase(
    origin,
    'app',
    packageFiles('app'),
  );
  await writeManifest(atRoot(temp), [app]);
  return loaderIn(temp, runner).load();
}
