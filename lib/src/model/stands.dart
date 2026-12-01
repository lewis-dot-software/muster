import 'codebase.dart';
import 'content_hash.dart';
import 'git_codebase.dart';
import 'package.dart';
import 'stamp.dart';
import 'stamped_codebase.dart';
import 'stamped_package.dart';
import 'stamped_package_of.dart';
import 'survey.dart';
import 'surveyed_package.dart';
import 'worktree.dart';

/// Whether [codebase]'s checkout stands, from what [survey] read of it
/// alone.
///
/// It stands exactly where its stamp names the codebase as its manifest
/// does and the SDK on `PATH`, the package it hands out is there, each
/// package the stamp names holds the lock and the package config stamped, a
/// kept lock's source beside its manifest unchanged too, and, for a git
/// codebase, its `HEAD` is the commit and its tracked files hold the edits
/// stamped, which a resolve may leave, and no other.
bool stands(Codebase codebase, Survey survey) {
  final Stamp? stamp = survey.stamp;
  if (stamp == null) {
    return false;
  }
  return stamp.kind.codebase == codebase &&
      stamp.sdk == survey.sdk &&
      survey.there &&
      _atPin(stamp.kind, survey.worktree) &&
      Package.values.every(
        (Package package) => switch (stampedPackageOf(stamp, package)) {
          final StampedPackage stamped => _holds(
            stamped,
            survey.packages[package],
          ),
          null => true,
        },
      );
}

/// Whether [worktree] stands at the pin [kind] stamps, holding the edits it
/// stamps alone, which a hosted codebase's checkout, holding no git, always
/// does.
bool _atPin(StampedCodebase kind, Worktree? worktree) => switch (kind) {
  StampedGit(:final GitCodebase git, :final ContentHash? edits) =>
    worktree != null && worktree.head == git.commit && worktree.edits == edits,
  StampedHosted() => true,
};

bool _holds(StampedPackage stamped, SurveyedPackage? surveyed) =>
    surveyed != null &&
    surveyed.lock == stamped.lock &&
    surveyed.packageConfig == stamped.packageConfig &&
    switch (stamped.source) {
      .committed => true,
      .kept => surveyed.keptLock == stamped.lock,
    };
