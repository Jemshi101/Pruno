import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/links/link_models.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// Makes and removes links: opening the link opens the target folder or
/// file. Removing a link never touches the target.
class LinkRepository {
  LinkRepository({
    required this.platformService,
    required this.settingsStore,
    required this.activityLog,
  });

  final PlatformService platformService;
  final SettingsStore settingsStore;
  final ActivityLogRepository activityLog;

  String _norm(String path) {
    final n = p.normalize(p.absolute(path));
    return platformService.caseInsensitivePaths ? n.toLowerCase() : n;
  }

  /// Whether a link at [link] to [target] can be made, and what it means.
  LinkCheck check(String link, String target, List<DriveInfo> drives) {
    final targetType = FileSystemEntity.typeSync(target);
    final linkType = FileSystemEntity.typeSync(link, followLinks: false);
    final linkExists = linkType != FileSystemEntityType.notFound;
    final linkIsLink = linkType == FileSystemEntityType.link;
    final targetIsFolder = targetType == FileSystemEntityType.directory;
    final l = _norm(link);
    final t = _norm(target);
    final linkDrive = platformService.driveOf(link, drives);
    LinkProblem? problem;
    if (targetType == FileSystemEntityType.notFound) {
      problem = LinkProblem.targetMissing;
    } else if (l == t) {
      problem = LinkProblem.samePath;
    } else if (p.isWithin(t, l)) {
      problem = LinkProblem.linkInsideTarget;
    } else if (p.isWithin(l, t) && !linkIsLink) {
      problem = LinkProblem.targetInsideLink;
    } else if (!platformService.isUserDeletable(link, drives)) {
      problem = LinkProblem.protectedLocation;
    } else if (linkIsLink && _pointsTo(link, target)) {
      problem = LinkProblem.alreadyLinked;
    }
    return LinkCheck(
      problem: problem,
      targetIsFolder: targetIsFolder,
      linkExists: linkExists,
      linkIsLink: linkIsLink,
      sameDrive:
          linkDrive != null &&
          linkDrive == platformService.driveOf(target, drives),
    );
  }

  bool _pointsTo(String link, String target) {
    try {
      return _norm(File(link).resolveSymbolicLinksSync()) ==
          _norm(File(target).resolveSymbolicLinksSync());
    } on FileSystemException {
      return false;
    }
  }

  /// Creates the link. Something already at [link] is moved to the Recycle
  /// Bin first (or, if it is a link itself, just removed). A [hard] link is
  /// for files on the same drive.
  Future<LinkRecord> create(
    String link,
    String target,
    List<DriveInfo> drives, {
    bool hard = false,
  }) async {
    final found = check(link, target, drives);
    if (found.problem != null) {
      throw LinkException('Cannot link ${found.problem!.name}');
    }
    if (hard && (found.targetIsFolder || !found.sameDrive)) {
      throw LinkException('A hard link needs a file on the same drive');
    }
    if (found.linkIsLink) {
      Link(link).deleteSync();
    } else if (found.linkExists) {
      final failed = await platformService.moveToTrash([link]);
      if (failed.isNotEmpty) {
        throw LinkException(
          'Could not move $link to the Recycle Bin: ${failed.values.first}',
        );
      }
    }
    Directory(p.dirname(link)).createSync(recursive: true);
    final kind = found.targetIsFolder
        ? LinkKind.folder
        : hard
        ? LinkKind.hard
        : LinkKind.file;
    final error = found.targetIsFolder
        ? await platformService.createDirectoryLink(link, target)
        : await platformService.createFileLink(link, target, hard: hard);
    if (error != null) throw LinkException(error);
    if (health(_record(link, target, kind, found)) != LinkHealth.ok) {
      throw LinkException('The link was created but does not open $target');
    }
    final record = _record(link, target, kind, found);
    await settingsStore.saveLinks([
      for (final r in await settingsStore.links())
        if (_norm(r.link) != _norm(link)) r,
      record,
    ]);
    activityLog.add(
      'Linked $link -> $target (${kind.name} link)'
      '${found.linkExists && !found.linkIsLink ? '; what was there went to the Recycle Bin' : ''}',
    );
    return record;
  }

  LinkRecord _record(
    String link,
    String target,
    LinkKind kind,
    LinkCheck found,
  ) => LinkRecord(
    id: link,
    link: link,
    target: target,
    kind: kind,
    createdAt: DateTime.now(),
    replaced: found.linkExists && !found.linkIsLink,
  );

  Future<List<LinkRecord>> records() => settingsStore.links();

  /// Whether [record]'s link is still there and still opens its target.
  LinkHealth health(LinkRecord record) {
    final target = FileSystemEntity.typeSync(record.target);
    if (target == FileSystemEntityType.notFound) {
      return LinkHealth.targetMissing;
    }
    final link = FileSystemEntity.typeSync(record.link, followLinks: false);
    final present = record.kind == LinkKind.hard
        ? link == FileSystemEntityType.file
        : link == FileSystemEntityType.link;
    return present ? LinkHealth.ok : LinkHealth.linkMissing;
  }

  /// Removes only the link and forgets it. The target stays. A hard link
  /// is removed only while its target still exists, so no data is lost.
  Future<void> remove(LinkRecord record) async {
    final type = FileSystemEntity.typeSync(record.link, followLinks: false);
    if (record.kind == LinkKind.hard) {
      if (type == FileSystemEntityType.file) {
        if (!File(record.target).existsSync()) {
          throw LinkException(
            '${record.target} is gone; ${record.link} is now the only copy',
          );
        }
        File(record.link).deleteSync();
      }
    } else if (type == FileSystemEntityType.link) {
      Link(record.link).deleteSync();
    } else if (type != FileSystemEntityType.notFound) {
      throw LinkException(
        '${record.link} is no longer a link; it was left alone',
      );
    }
    await settingsStore.saveLinks([
      for (final r in await settingsStore.links())
        if (r.id != record.id) r,
    ]);
    activityLog.add('Removed link ${record.link} (target kept)');
  }
}

class LinkException implements Exception {
  LinkException(this.message);
  final String message;
  @override
  String toString() => message;
}
