// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class S {
  S();

  static S? _current;

  static S get current {
    assert(
      _current != null,
      'No instance of S was loaded. Try to initialize the S delegate before accessing S.current.',
    );
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<S> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = S();
      S._current = instance;

      return instance;
    });
  }

  static S of(BuildContext context) {
    final instance = S.maybeOf(context);
    assert(
      instance != null,
      'No instance of S present in the widget tree. Did you add S.delegate in localizationsDelegates?',
    );
    return instance!;
  }

  static S? maybeOf(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  /// `Pruno`
  String get labelAppName {
    return Intl.message('Pruno', name: 'labelAppName', desc: '', args: []);
  }

  /// `OK`
  String get btnOk {
    return Intl.message('OK', name: 'btnOk', desc: '', args: []);
  }

  /// `Cancel`
  String get btnCancel {
    return Intl.message('Cancel', name: 'btnCancel', desc: '', args: []);
  }

  /// `Start`
  String get btnStart {
    return Intl.message('Start', name: 'btnStart', desc: '', args: []);
  }

  /// `Move`
  String get btnMove {
    return Intl.message('Move', name: 'btnMove', desc: '', args: []);
  }

  /// `Move back`
  String get btnMoveBack {
    return Intl.message('Move back', name: 'btnMoveBack', desc: '', args: []);
  }

  /// `Delete`
  String get btnDelete {
    return Intl.message('Delete', name: 'btnDelete', desc: '', args: []);
  }

  /// `Clear`
  String get btnClear {
    return Intl.message('Clear', name: 'btnClear', desc: '', args: []);
  }

  /// `Save`
  String get btnSave {
    return Intl.message('Save', name: 'btnSave', desc: '', args: []);
  }

  /// `Discard`
  String get btnDiscard {
    return Intl.message('Discard', name: 'btnDiscard', desc: '', args: []);
  }

  /// `Refresh`
  String get btnRefresh {
    return Intl.message('Refresh', name: 'btnRefresh', desc: '', args: []);
  }

  /// `Remove`
  String get btnRemove {
    return Intl.message('Remove', name: 'btnRemove', desc: '', args: []);
  }

  /// `Try again`
  String get btnTryAgain {
    return Intl.message('Try again', name: 'btnTryAgain', desc: '', args: []);
  }

  /// `Continue anyway`
  String get btnContinueAnyway {
    return Intl.message(
      'Continue anyway',
      name: 'btnContinueAnyway',
      desc: '',
      args: [],
    );
  }

  /// `Choose folder…`
  String get btnChooseFolder {
    return Intl.message(
      'Choose folder…',
      name: 'btnChooseFolder',
      desc: '',
      args: [],
    );
  }

  /// `Show in file manager`
  String get btnShowInFileManager {
    return Intl.message(
      'Show in file manager',
      name: 'btnShowInFileManager',
      desc: '',
      args: [],
    );
  }

  /// `Recycle Bin`
  String get labelRecycleBin {
    return Intl.message(
      'Recycle Bin',
      name: 'labelRecycleBin',
      desc: '',
      args: [],
    );
  }

  /// `Trash`
  String get labelTrash {
    return Intl.message('Trash', name: 'labelTrash', desc: '', args: []);
  }

  /// `Open folder`
  String get btnOpenFolder {
    return Intl.message(
      'Open folder',
      name: 'btnOpenFolder',
      desc: '',
      args: [],
    );
  }

  /// `Move to {bin}`
  String btnMoveToRecycleBin(String bin) {
    return Intl.message(
      'Move to $bin',
      name: 'btnMoveToRecycleBin',
      desc: '',
      args: [bin],
    );
  }

  /// `Drives`
  String get labelNavDrives {
    return Intl.message('Drives', name: 'labelNavDrives', desc: '', args: []);
  }

  /// `Clean up`
  String get labelNavCleanUp {
    return Intl.message(
      'Clean up',
      name: 'labelNavCleanUp',
      desc: '',
      args: [],
    );
  }

  /// `Explore`
  String get labelNavExplore {
    return Intl.message('Explore', name: 'labelNavExplore', desc: '', args: []);
  }

  /// `Relocate`
  String get labelNavRelocate {
    return Intl.message(
      'Relocate',
      name: 'labelNavRelocate',
      desc: '',
      args: [],
    );
  }

  /// `Links`
  String get labelNavLinks {
    return Intl.message('Links', name: 'labelNavLinks', desc: '', args: []);
  }

  /// `Activity`
  String get labelNavActivity {
    return Intl.message(
      'Activity',
      name: 'labelNavActivity',
      desc: '',
      args: [],
    );
  }

  /// `Settings`
  String get labelNavSettings {
    return Intl.message(
      'Settings',
      name: 'labelNavSettings',
      desc: '',
      args: [],
    );
  }

  /// `Pruno`
  String get menuApp {
    return Intl.message('Pruno', name: 'menuApp', desc: '', args: []);
  }

  /// `Go`
  String get menuGo {
    return Intl.message('Go', name: 'menuGo', desc: '', args: []);
  }

  /// `Window`
  String get menuWindow {
    return Intl.message('Window', name: 'menuWindow', desc: '', args: []);
  }

  /// `Starting…`
  String get labelStarting {
    return Intl.message('Starting…', name: 'labelStarting', desc: '', args: []);
  }

  /// `Your drives`
  String get titleDrives {
    return Intl.message('Your drives', name: 'titleDrives', desc: '', args: []);
  }

  /// `Pick the drives to scan. Nothing is deleted until you review the results.`
  String get messageDrivesIntro {
    return Intl.message(
      'Pick the drives to scan. Nothing is deleted until you review the results.',
      name: 'messageDrivesIntro',
      desc: '',
      args: [],
    );
  }

  /// `Some cleanups need administrator rights`
  String get titleAdminNeeded {
    return Intl.message(
      'Some cleanups need administrator rights',
      name: 'titleAdminNeeded',
      desc: '',
      args: [],
    );
  }

  /// `Windows temp files, update downloads, hibernation and WinSxS are skipped until you restart as administrator.`
  String get messageAdminNeeded {
    return Intl.message(
      'Windows temp files, update downloads, hibernation and WinSxS are skipped until you restart as administrator.',
      name: 'messageAdminNeeded',
      desc: '',
      args: [],
    );
  }

  /// `Restart as administrator`
  String get btnRestartAsAdmin {
    return Intl.message(
      'Restart as administrator',
      name: 'btnRestartAsAdmin',
      desc: '',
      args: [],
    );
  }

  /// `Could not restart as administrator.`
  String get errRestartAsAdmin {
    return Intl.message(
      'Could not restart as administrator.',
      name: 'errRestartAsAdmin',
      desc: '',
      args: [],
    );
  }

  /// `Pruno cannot see every folder yet`
  String get titleFullDiskAccess {
    return Intl.message(
      'Pruno cannot see every folder yet',
      name: 'titleFullDiskAccess',
      desc: '',
      args: [],
    );
  }

  /// `macOS keeps some folders, like Mail, Safari and other apps’ data, private until you give Pruno Full Disk Access. Until then those folders are skipped and their sizes are missing. Turn on Pruno in System Settings → Privacy & Security → Full Disk Access, then reopen Pruno.`
  String get messageFullDiskAccess {
    return Intl.message(
      'macOS keeps some folders, like Mail, Safari and other apps’ data, private until you give Pruno Full Disk Access. Until then those folders are skipped and their sizes are missing. Turn on Pruno in System Settings → Privacy & Security → Full Disk Access, then reopen Pruno.',
      name: 'messageFullDiskAccess',
      desc: '',
      args: [],
    );
  }

  /// `Open System Settings`
  String get btnOpenSystemSettings {
    return Intl.message(
      'Open System Settings',
      name: 'btnOpenSystemSettings',
      desc: '',
      args: [],
    );
  }

  /// `Check again`
  String get btnCheckAgain {
    return Intl.message(
      'Check again',
      name: 'btnCheckAgain',
      desc: '',
      args: [],
    );
  }

  /// `Could not read drives: {error}`
  String errReadDrives(Object error) {
    return Intl.message(
      'Could not read drives: $error',
      name: 'errReadDrives',
      desc: '',
      args: [error],
    );
  }

  /// `{count, plural, =1{Scan 1 drive} other{Scan {count} drives}}`
  String btnScanDrives(int count) {
    return Intl.plural(
      count,
      one: 'Scan 1 drive',
      other: 'Scan $count drives',
      name: 'btnScanDrives',
      desc: '',
      args: [count],
    );
  }

  /// `Scan failed: {error}`
  String errScanFailed(Object error) {
    return Intl.message(
      'Scan failed: $error',
      name: 'errScanFailed',
      desc: '',
      args: [error],
    );
  }

  /// `Cleaning failed: {error}`
  String errCleaningFailed(Object error) {
    return Intl.message(
      'Cleaning failed: $error',
      name: 'errCleaningFailed',
      desc: '',
      args: [error],
    );
  }

  /// `{free} free of {total}`
  String labelFreeOf(Object free, Object total) {
    return Intl.message(
      '$free free of $total',
      name: 'labelFreeOf',
      desc: '',
      args: [free, total],
    );
  }

  /// `{size} free`
  String labelFree(Object size) {
    return Intl.message(
      '$size free',
      name: 'labelFree',
      desc: '',
      args: [size],
    );
  }

  /// `System`
  String get labelSystem {
    return Intl.message('System', name: 'labelSystem', desc: '', args: []);
  }

  /// `SSD`
  String get labelSsd {
    return Intl.message('SSD', name: 'labelSsd', desc: '', args: []);
  }

  /// `HDD`
  String get labelHdd {
    return Intl.message('HDD', name: 'labelHdd', desc: '', args: []);
  }

  /// `Removable`
  String get labelRemovable {
    return Intl.message(
      'Removable',
      name: 'labelRemovable',
      desc: '',
      args: [],
    );
  }

  /// `Health warning`
  String get labelHealthWarning {
    return Intl.message(
      'Health warning',
      name: 'labelHealthWarning',
      desc: '',
      args: [],
    );
  }

  /// `Unhealthy`
  String get labelUnhealthy {
    return Intl.message(
      'Unhealthy',
      name: 'labelUnhealthy',
      desc: '',
      args: [],
    );
  }

  /// `Safe`
  String get labelRiskSafe {
    return Intl.message('Safe', name: 'labelRiskSafe', desc: '', args: []);
  }

  /// `Re-downloads`
  String get labelRiskModerate {
    return Intl.message(
      'Re-downloads',
      name: 'labelRiskModerate',
      desc: '',
      args: [],
    );
  }

  /// `Advanced`
  String get labelRiskAdvanced {
    return Intl.message(
      'Advanced',
      name: 'labelRiskAdvanced',
      desc: '',
      args: [],
    );
  }

  /// `Scan your drives to see what can be cleaned.`
  String get messageScanToSeeResults {
    return Intl.message(
      'Scan your drives to see what can be cleaned.',
      name: 'messageScanToSeeResults',
      desc: '',
      args: [],
    );
  }

  /// `Nothing to clean.`
  String get messageNothingToClean {
    return Intl.message(
      'Nothing to clean.',
      name: 'messageNothingToClean',
      desc: '',
      args: [],
    );
  }

  /// `Go to drives`
  String get btnGoToDrives {
    return Intl.message(
      'Go to drives',
      name: 'btnGoToDrives',
      desc: '',
      args: [],
    );
  }

  /// `Up to {size} can be freed`
  String titleCanBeFreed(Object size) {
    return Intl.message(
      'Up to $size can be freed',
      name: 'titleCanBeFreed',
      desc: '',
      args: [size],
    );
  }

  /// `Review what is selected, then clean. Open a folder with the arrow to untick what you want to keep, or delete parts of it right away.`
  String get messageReviewResults {
    return Intl.message(
      'Review what is selected, then clean. Open a folder with the arrow to untick what you want to keep, or delete parts of it right away.',
      name: 'messageReviewResults',
      desc: '',
      args: [],
    );
  }

  /// `Scan again`
  String get btnScanAgain {
    return Intl.message('Scan again', name: 'btnScanAgain', desc: '', args: []);
  }

  /// `Dry run: shows what would be removed, deletes nothing`
  String get labelDryRunOn {
    return Intl.message(
      'Dry run: shows what would be removed, deletes nothing',
      name: 'labelDryRunOn',
      desc: '',
      args: [],
    );
  }

  /// `Dry run off: files will be deleted`
  String get labelDryRunOff {
    return Intl.message(
      'Dry run off: files will be deleted',
      name: 'labelDryRunOff',
      desc: '',
      args: [],
    );
  }

  /// `Preview {size}`
  String btnPreviewSize(Object size) {
    return Intl.message(
      'Preview $size',
      name: 'btnPreviewSize',
      desc: '',
      args: [size],
    );
  }

  /// `Clean {size}`
  String btnCleanSize(Object size) {
    return Intl.message(
      'Clean $size',
      name: 'btnCleanSize',
      desc: '',
      args: [size],
    );
  }

  /// `Delete {size}?`
  String titleDeleteSize(Object size) {
    return Intl.message(
      'Delete $size?',
      name: 'titleDeleteSize',
      desc: '',
      args: [size],
    );
  }

  /// `{count} cleanups will run. This cannot be undone.`
  String messageCleanupsWillRun(Object count) {
    return Intl.message(
      '$count cleanups will run. This cannot be undone.',
      name: 'messageCleanupsWillRun',
      desc: '',
      args: [count],
    );
  }

  /// `Before you continue:`
  String get labelBeforeYouContinue {
    return Intl.message(
      'Before you continue:',
      name: 'labelBeforeYouContinue',
      desc: '',
      args: [],
    );
  }

  /// `• {name}: {warning}`
  String labelBulletWarning(Object name, Object warning) {
    return Intl.message(
      '• $name: $warning',
      name: 'labelBulletWarning',
      desc: '',
      args: [name, warning],
    );
  }

  /// `Dry run: {size} would be freed`
  String titleDryRunFreed(Object size) {
    return Intl.message(
      'Dry run: $size would be freed',
      name: 'titleDryRunFreed',
      desc: '',
      args: [size],
    );
  }

  /// `{size} freed`
  String titleFreed(Object size) {
    return Intl.message(
      '$size freed',
      name: 'titleFreed',
      desc: '',
      args: [size],
    );
  }

  /// `{count} files were skipped because they are in use or need more rights. See Activity for details.`
  String messageFilesSkipped(Object count) {
    return Intl.message(
      '$count files were skipped because they are in use or need more rights. See Activity for details.',
      name: 'messageFilesSkipped',
      desc: '',
      args: [count],
    );
  }

  /// `Nothing was deleted. Turn off dry run to clean.`
  String get messageNothingDeleted {
    return Intl.message(
      'Nothing was deleted. Turn off dry run to clean.',
      name: 'messageNothingDeleted',
      desc: '',
      args: [],
    );
  }

  /// `All selected items were cleaned.`
  String get messageAllCleaned {
    return Intl.message(
      'All selected items were cleaned.',
      name: 'messageAllCleaned',
      desc: '',
      args: [],
    );
  }

  /// `View activity`
  String get btnViewActivity {
    return Intl.message(
      'View activity',
      name: 'btnViewActivity',
      desc: '',
      args: [],
    );
  }

  /// `Unknown`
  String get labelSizeUnknown {
    return Intl.message(
      'Unknown',
      name: 'labelSizeUnknown',
      desc: '',
      args: [],
    );
  }

  /// `Explore`
  String get titleExplore {
    return Intl.message('Explore', name: 'titleExplore', desc: '', args: []);
  }

  /// `See what takes up space, find big and duplicate files, and move them to the {bin}.`
  String messageExploreIntro(String bin) {
    return Intl.message(
      'See what takes up space, find big and duplicate files, and move them to the $bin.',
      name: 'messageExploreIntro',
      desc: '',
      args: [bin],
    );
  }

  /// `Space map`
  String get labelTabSpaceMap {
    return Intl.message(
      'Space map',
      name: 'labelTabSpaceMap',
      desc: '',
      args: [],
    );
  }

  /// `Largest files`
  String get labelTabLargestFiles {
    return Intl.message(
      'Largest files',
      name: 'labelTabLargestFiles',
      desc: '',
      args: [],
    );
  }

  /// `Duplicates`
  String get labelTabDuplicates {
    return Intl.message(
      'Duplicates',
      name: 'labelTabDuplicates',
      desc: '',
      args: [],
    );
  }

  /// `Measuring…`
  String get labelMeasuring {
    return Intl.message(
      'Measuring…',
      name: 'labelMeasuring',
      desc: '',
      args: [],
    );
  }

  /// `Comparing files…`
  String get labelComparing {
    return Intl.message(
      'Comparing files…',
      name: 'labelComparing',
      desc: '',
      args: [],
    );
  }

  /// `Measuring… {files} files, {size} · {path}`
  String labelMeasuringProgress(Object files, Object size, Object path) {
    return Intl.message(
      'Measuring… $files files, $size · $path',
      name: 'labelMeasuringProgress',
      desc: '',
      args: [files, size, path],
    );
  }

  /// `Comparing files… {files} files checked, {hashed} hashed · {path}`
  String labelComparingProgress(Object files, Object hashed, Object path) {
    return Intl.message(
      'Comparing files… $files files checked, $hashed hashed · $path',
      name: 'labelComparingProgress',
      desc: '',
      args: [files, hashed, path],
    );
  }

  /// `Analysis failed: {error}`
  String errAnalysisFailed(Object error) {
    return Intl.message(
      'Analysis failed: $error',
      name: 'errAnalysisFailed',
      desc: '',
      args: [error],
    );
  }

  /// `Duplicate search failed: {error}`
  String errDuplicateSearchFailed(Object error) {
    return Intl.message(
      'Duplicate search failed: $error',
      name: 'errDuplicateSearchFailed',
      desc: '',
      args: [error],
    );
  }

  /// `Move {name} to the {bin}?`
  String titleTrashItem(Object name, String bin) {
    return Intl.message(
      'Move $name to the $bin?',
      name: 'titleTrashItem',
      desc: '',
      args: [name, bin],
    );
  }

  /// `Move {count} items to the {bin}?`
  String titleTrashItems(Object count, String bin) {
    return Intl.message(
      'Move $count items to the $bin?',
      name: 'titleTrashItems',
      desc: '',
      args: [count, bin],
    );
  }

  /// `{size} will be freed once the {bin} is emptied. You can restore items from the {bin} until then.`
  String messageTrashInfo(Object size, String bin) {
    return Intl.message(
      '$size will be freed once the $bin is emptied. You can restore items from the $bin until then.',
      name: 'messageTrashInfo',
      desc: '',
      args: [size, bin],
    );
  }

  /// `Moved {count} items to the {bin}`
  String messageTrashed(Object count, String bin) {
    return Intl.message(
      'Moved $count items to the $bin',
      name: 'messageTrashed',
      desc: '',
      args: [count, bin],
    );
  }

  /// `Moved {moved} items; {failed} could not be moved (protected or in use, see Activity)`
  String messageTrashedPartly(Object moved, Object failed) {
    return Intl.message(
      'Moved $moved items; $failed could not be moved (protected or in use, see Activity)',
      name: 'messageTrashedPartly',
      desc: '',
      args: [moved, failed],
    );
  }

  /// `Analyze`
  String get btnAnalyze {
    return Intl.message('Analyze', name: 'btnAnalyze', desc: '', args: []);
  }

  /// `Analyze again`
  String get btnAnalyzeAgain {
    return Intl.message(
      'Analyze again',
      name: 'btnAnalyzeAgain',
      desc: '',
      args: [],
    );
  }

  /// `Measuring… large drives can take a few minutes.`
  String get messageMeasuringLarge {
    return Intl.message(
      'Measuring… large drives can take a few minutes.',
      name: 'messageMeasuringLarge',
      desc: '',
      args: [],
    );
  }

  /// `Analyze {root} to see what takes up space.`
  String messageAnalyzeRoot(Object root) {
    return Intl.message(
      'Analyze $root to see what takes up space.',
      name: 'messageAnalyzeRoot',
      desc: '',
      args: [root],
    );
  }

  /// `a drive`
  String get labelADrive {
    return Intl.message('a drive', name: 'labelADrive', desc: '', args: []);
  }

  /// `Move to another drive…`
  String get btnMoveToAnotherDrive {
    return Intl.message(
      'Move to another drive…',
      name: 'btnMoveToAnotherDrive',
      desc: '',
      args: [],
    );
  }

  /// `Protected system location`
  String get labelProtectedLocation {
    return Intl.message(
      'Protected system location',
      name: 'labelProtectedLocation',
      desc: '',
      args: [],
    );
  }

  /// `Run Analyze on the Space map tab to list the largest files.`
  String get messageRunAnalyzeFirst {
    return Intl.message(
      'Run Analyze on the Space map tab to list the largest files.',
      name: 'messageRunAnalyzeFirst',
      desc: '',
      args: [],
    );
  }

  /// `No files over 10 MB.`
  String get messageNoLargeFiles {
    return Intl.message(
      'No files over 10 MB.',
      name: 'messageNoLargeFiles',
      desc: '',
      args: [],
    );
  }

  /// `{folder} · modified {date}`
  String labelFileDetails(Object folder, Object date) {
    return Intl.message(
      '$folder · modified $date',
      name: 'labelFileDetails',
      desc: '',
      args: [folder, date],
    );
  }

  /// `{folder} · modified {date} · protected`
  String labelFileDetailsProtected(Object folder, Object date) {
    return Intl.message(
      '$folder · modified $date · protected',
      name: 'labelFileDetailsProtected',
      desc: '',
      args: [folder, date],
    );
  }

  /// `Find duplicates`
  String get btnFindDuplicates {
    return Intl.message(
      'Find duplicates',
      name: 'btnFindDuplicates',
      desc: '',
      args: [],
    );
  }

  /// `Search again`
  String get btnSearchAgain {
    return Intl.message(
      'Search again',
      name: 'btnSearchAgain',
      desc: '',
      args: [],
    );
  }

  /// `Find files over 1 MB with identical content in {root}.`
  String messageFindDuplicatesIn(Object root) {
    return Intl.message(
      'Find files over 1 MB with identical content in $root.',
      name: 'messageFindDuplicatesIn',
      desc: '',
      args: [root],
    );
  }

  /// `{groups} groups · {size} in extra copies`
  String labelDuplicateSummary(Object groups, Object size) {
    return Intl.message(
      '$groups groups · $size in extra copies',
      name: 'labelDuplicateSummary',
      desc: '',
      args: [groups, size],
    );
  }

  /// `Select all but the oldest copy`
  String get btnSelectAllButOldest {
    return Intl.message(
      'Select all but the oldest copy',
      name: 'btnSelectAllButOldest',
      desc: '',
      args: [],
    );
  }

  /// `No duplicates found.`
  String get messageNoDuplicates {
    return Intl.message(
      'No duplicates found.',
      name: 'messageNoDuplicates',
      desc: '',
      args: [],
    );
  }

  /// `{name} · {copies} copies · {size} each`
  String labelDuplicateGroup(Object name, Object copies, Object size) {
    return Intl.message(
      '$name · $copies copies · $size each',
      name: 'labelDuplicateGroup',
      desc: '',
      args: [name, copies, size],
    );
  }

  /// `Oldest · modified {date}`
  String labelOldestModified(Object date) {
    return Intl.message(
      'Oldest · modified $date',
      name: 'labelOldestModified',
      desc: '',
      args: [date],
    );
  }

  /// `modified {date}`
  String labelModified(Object date) {
    return Intl.message(
      'modified $date',
      name: 'labelModified',
      desc: '',
      args: [date],
    );
  }

  /// `Every copy of {name} is selected. Keep at least one copy of each file.`
  String errKeepOneCopy(Object name) {
    return Intl.message(
      'Every copy of $name is selected. Keep at least one copy of each file.',
      name: 'errKeepOneCopy',
      desc: '',
      args: [name],
    );
  }

  /// `Tick files to remove them`
  String get labelTickToRemove {
    return Intl.message(
      'Tick files to remove them',
      name: 'labelTickToRemove',
      desc: '',
      args: [],
    );
  }

  /// `{count} selected · {size}`
  String labelSelectedSize(Object count, Object size) {
    return Intl.message(
      '$count selected · $size',
      name: 'labelSelectedSize',
      desc: '',
      args: [count, size],
    );
  }

  /// `Move to another drive`
  String get titleRelocate {
    return Intl.message(
      'Move to another drive',
      name: 'titleRelocate',
      desc: '',
      args: [],
    );
  }

  /// `Free the system drive by moving developer caches and rarely used folders to another drive. Every move is copied, checked, and can be moved back.`
  String get messageRelocateIntro {
    return Intl.message(
      'Free the system drive by moving developer caches and rarely used folders to another drive. Every move is copied, checked, and can be moved back.',
      name: 'messageRelocateIntro',
      desc: '',
      args: [],
    );
  }

  /// `Target drive`
  String get titleTargetDrive {
    return Intl.message(
      'Target drive',
      name: 'titleTargetDrive',
      desc: '',
      args: [],
    );
  }

  /// `Where moved data goes. A folder named Pruno is used on that drive.`
  String get messageTargetDrive {
    return Intl.message(
      'Where moved data goes. A folder named Pruno is used on that drive.',
      name: 'messageTargetDrive',
      desc: '',
      args: [],
    );
  }

  /// `No target picked yet.`
  String get messageNoTarget {
    return Intl.message(
      'No target picked yet.',
      name: 'messageNoTarget',
      desc: '',
      args: [],
    );
  }

  /// `Can't use that folder: {problem}`
  String errCantUseFolder(Object problem) {
    return Intl.message(
      'Can\'t use that folder: $problem',
      name: 'errCantUseFolder',
      desc: '',
      args: [problem],
    );
  }

  /// `Unknown drive`
  String get labelUnknownDrive {
    return Intl.message(
      'Unknown drive',
      name: 'labelUnknownDrive',
      desc: '',
      args: [],
    );
  }

  /// `System drive`
  String get labelSystemDrive {
    return Intl.message(
      'System drive',
      name: 'labelSystemDrive',
      desc: '',
      args: [],
    );
  }

  /// `Unhealthy disk`
  String get labelUnhealthyDisk {
    return Intl.message(
      'Unhealthy disk',
      name: 'labelUnhealthyDisk',
      desc: '',
      args: [],
    );
  }

  /// `Less than 10% free`
  String get labelLowFreeSpace {
    return Intl.message(
      'Less than 10% free',
      name: 'labelLowFreeSpace',
      desc: '',
      args: [],
    );
  }

  /// `exFAT, FAT and NTFS drives can’t keep file permissions`
  String get labelLimitedFileSystem {
    return Intl.message(
      'exFAT, FAT and NTFS drives can’t keep file permissions',
      name: 'labelLimitedFileSystem',
      desc: '',
      args: [],
    );
  }

  /// `Developer caches`
  String get titleDevCaches {
    return Intl.message(
      'Developer caches',
      name: 'titleDevCaches',
      desc: '',
      args: [],
    );
  }

  /// `Moved the proper way: the files are copied, then the tool's environment variable points to the new folder.`
  String get messageDevCaches {
    return Intl.message(
      'Moved the proper way: the files are copied, then the tool\'s environment variable points to the new folder.',
      name: 'messageDevCaches',
      desc: '',
      args: [],
    );
  }

  /// `Could not read cache locations: {error}`
  String errReadCaches(Object error) {
    return Intl.message(
      'Could not read cache locations: $error',
      name: 'errReadCaches',
      desc: '',
      args: [error],
    );
  }

  /// `Moved by Pruno`
  String get labelMovedByPruno {
    return Intl.message(
      'Moved by Pruno',
      name: 'labelMovedByPruno',
      desc: '',
      args: [],
    );
  }

  /// `Not found`
  String get labelNotFound {
    return Intl.message('Not found', name: 'labelNotFound', desc: '', args: []);
  }

  /// `Default location`
  String get labelDefaultLocation {
    return Intl.message(
      'Default location',
      name: 'labelDefaultLocation',
      desc: '',
      args: [],
    );
  }

  /// `Custom location ({envVar})`
  String labelCustomLocation(Object envVar) {
    return Intl.message(
      'Custom location ($envVar)',
      name: 'labelCustomLocation',
      desc: '',
      args: [envVar],
    );
  }

  /// `Slower on HDD`
  String get labelSlowerOnHdd {
    return Intl.message(
      'Slower on HDD',
      name: 'labelSlowerOnHdd',
      desc: '',
      args: [],
    );
  }

  /// `Move {name} back?`
  String titleMoveBackName(Object name) {
    return Intl.message(
      'Move $name back?',
      name: 'titleMoveBackName',
      desc: '',
      args: [name],
    );
  }

  /// `From {from}\nto {to}`
  String messageFromTo(Object from, Object to) {
    return Intl.message(
      'From $from\nto $to',
      name: 'messageFromTo',
      desc: '',
      args: [from, to],
    );
  }

  /// `The files are copied back and checked, {envVar} is restored, then the moved copy is removed.`
  String messageUndoCache(Object envVar) {
    return Intl.message(
      'The files are copied back and checked, $envVar is restored, then the moved copy is removed.',
      name: 'messageUndoCache',
      desc: '',
      args: [envVar],
    );
  }

  /// `Close: {programs}.`
  String messageCloseProcesses(Object programs) {
    return Intl.message(
      'Close: $programs.',
      name: 'messageCloseProcesses',
      desc: '',
      args: [programs],
    );
  }

  /// `{name} moved back. Restart terminals and IDEs.`
  String messageMovedBack(Object name) {
    return Intl.message(
      '$name moved back. Restart terminals and IDEs.',
      name: 'messageMovedBack',
      desc: '',
      args: [name],
    );
  }

  /// `Move {name}?`
  String titleMoveName(Object name) {
    return Intl.message(
      'Move $name?',
      name: 'titleMoveName',
      desc: '',
      args: [name],
    );
  }

  /// `Steps: copy → check every file → set {envVar} → remove the old copy. Nothing is removed if any step fails.`
  String messageCacheSteps(Object envVar) {
    return Intl.message(
      'Steps: copy → check every file → set $envVar → remove the old copy. Nothing is removed if any step fails.',
      name: 'messageCacheSteps',
      desc: '',
      args: [envVar],
    );
  }

  /// `Steps: copy → check every file → set {envVar} and update PATH → remove the old copy. Nothing is removed if any step fails.`
  String messageCacheStepsPath(Object envVar) {
    return Intl.message(
      'Steps: copy → check every file → set $envVar and update PATH → remove the old copy. Nothing is removed if any step fails.',
      name: 'messageCacheStepsPath',
      desc: '',
      args: [envVar],
    );
  }

  /// `Close first: {programs}.`
  String messageCloseFirst(Object programs) {
    return Intl.message(
      'Close first: $programs.',
      name: 'messageCloseFirst',
      desc: '',
      args: [programs],
    );
  }

  /// `⚠ The target is a hard disk: builds that use this cache will be slower.`
  String get messageHddSlower {
    return Intl.message(
      '⚠ The target is a hard disk: builds that use this cache will be slower.',
      name: 'messageHddSlower',
      desc: '',
      args: [],
    );
  }

  /// `Restart terminals and IDEs afterwards so they see the new location.`
  String get messageRestartTools {
    return Intl.message(
      'Restart terminals and IDEs afterwards so they see the new location.',
      name: 'messageRestartTools',
      desc: '',
      args: [],
    );
  }

  /// `{name} moved. Restart terminals and IDEs.`
  String messageCacheMoved(Object name) {
    return Intl.message(
      '$name moved. Restart terminals and IDEs.',
      name: 'messageCacheMoved',
      desc: '',
      args: [name],
    );
  }

  /// `Moved folders`
  String get titleMovedFolders {
    return Intl.message(
      'Moved folders',
      name: 'titleMovedFolders',
      desc: '',
      args: [],
    );
  }

  /// `Old projects, installers, media… A link is left behind so existing paths keep working.`
  String get messageMovedFolders {
    return Intl.message(
      'Old projects, installers, media… A link is left behind so existing paths keep working.',
      name: 'messageMovedFolders',
      desc: '',
      args: [],
    );
  }

  /// `Move a folder…`
  String get btnMoveAFolder {
    return Intl.message(
      'Move a folder…',
      name: 'btnMoveAFolder',
      desc: '',
      args: [],
    );
  }

  /// `No folders moved yet. You can also right-click a folder in Explore → Space map.`
  String get messageNoFoldersMoved {
    return Intl.message(
      'No folders moved yet. You can also right-click a folder in Explore → Space map.',
      name: 'messageNoFoldersMoved',
      desc: '',
      args: [],
    );
  }

  /// `→ {target} · {size}`
  String labelMovedTo(Object target, Object size) {
    return Intl.message(
      '→ $target · $size',
      name: 'labelMovedTo',
      desc: '',
      args: [target, size],
    );
  }

  /// `Move this folder back?`
  String get titleMoveFolderBack {
    return Intl.message(
      'Move this folder back?',
      name: 'titleMoveFolderBack',
      desc: '',
      args: [],
    );
  }

  /// `The link is replaced by the real folder again.`
  String get messageLinkReplaced {
    return Intl.message(
      'The link is replaced by the real folder again.',
      name: 'messageLinkReplaced',
      desc: '',
      args: [],
    );
  }

  /// `Folder moved back.`
  String get messageFolderMovedBack {
    return Intl.message(
      'Folder moved back.',
      name: 'messageFolderMovedBack',
      desc: '',
      args: [],
    );
  }

  /// `Pick a target drive on the Relocate page first.`
  String get messagePickTargetFirst {
    return Intl.message(
      'Pick a target drive on the Relocate page first.',
      name: 'messagePickTargetFirst',
      desc: '',
      args: [],
    );
  }

  /// `From {from}\nto a folder under {to}.`
  String messageFromToUnder(Object from, Object to) {
    return Intl.message(
      'From $from\nto a folder under $to.',
      name: 'messageFromToUnder',
      desc: '',
      args: [from, to],
    );
  }

  /// `Steps: copy → check every file → remove the original. If any file is in use, nothing is removed.`
  String get messageFolderSteps {
    return Intl.message(
      'Steps: copy → check every file → remove the original. If any file is in use, nothing is removed.',
      name: 'messageFolderSteps',
      desc: '',
      args: [],
    );
  }

  /// `Leave a link at the old location (recommended)`
  String get labelLeaveLink {
    return Intl.message(
      'Leave a link at the old location (recommended)',
      name: 'labelLeaveLink',
      desc: '',
      args: [],
    );
  }

  /// `Shortcuts, scripts and apps that use the old path keep working.`
  String get messageLeaveLink {
    return Intl.message(
      'Shortcuts, scripts and apps that use the old path keep working.',
      name: 'messageLeaveLink',
      desc: '',
      args: [],
    );
  }

  /// `Moved {name}`
  String messageMovedName(Object name) {
    return Intl.message(
      'Moved $name',
      name: 'messageMovedName',
      desc: '',
      args: [name],
    );
  }

  /// `Not moved: {error}`
  String errNotMoved(Object error) {
    return Intl.message(
      'Not moved: $error',
      name: 'errNotMoved',
      desc: '',
      args: [error],
    );
  }

  /// `Close these programs first`
  String get titleClosePrograms {
    return Intl.message(
      'Close these programs first',
      name: 'titleClosePrograms',
      desc: '',
      args: [],
    );
  }

  /// `{programs}\n\nThey may be using the files. Close them and try again, or continue if you are sure they are idle.`
  String messageClosePrograms(Object programs) {
    return Intl.message(
      '$programs\n\nThey may be using the files. Close them and try again, or continue if you are sure they are idle.',
      name: 'messageClosePrograms',
      desc: '',
      args: [programs],
    );
  }

  /// `Please keep Pruno open until this finishes.`
  String get messageKeepOpen {
    return Intl.message(
      'Please keep Pruno open until this finishes.',
      name: 'messageKeepOpen',
      desc: '',
      args: [],
    );
  }

  /// `Rarely used folders`
  String get titleColdFolders {
    return Intl.message(
      'Rarely used folders',
      name: 'titleColdFolders',
      desc: '',
      args: [],
    );
  }

  /// `Folders over 500 MB on the system drive with nothing used for {days}+ days (change this in Settings).`
  String messageColdFolders(Object days) {
    return Intl.message(
      'Folders over 500 MB on the system drive with nothing used for $days+ days (change this in Settings).',
      name: 'messageColdFolders',
      desc: '',
      args: [days],
    );
  }

  /// `Find`
  String get btnFind {
    return Intl.message('Find', name: 'btnFind', desc: '', args: []);
  }

  /// `Searching… this reads every folder on the drive.`
  String get messageSearchingCold {
    return Intl.message(
      'Searching… this reads every folder on the drive.',
      name: 'messageSearchingCold',
      desc: '',
      args: [],
    );
  }

  /// `Nothing found.`
  String get messageNothingFound {
    return Intl.message(
      'Nothing found.',
      name: 'messageNothingFound',
      desc: '',
      args: [],
    );
  }

  /// `{size} · last used {date}`
  String labelLastUsed(Object size, Object date) {
    return Intl.message(
      '$size · last used $date',
      name: 'labelLastUsed',
      desc: '',
      args: [size, date],
    );
  }

  /// `Moving {count} folders`
  String labelMovingFolders(int count) {
    return Intl.message(
      'Moving $count folders',
      name: 'labelMovingFolders',
      desc: '',
      args: [count],
    );
  }

  /// `Moved {count} folders`
  String messageMovedFolderCount(int count) {
    return Intl.message(
      'Moved $count folders',
      name: 'messageMovedFolderCount',
      desc: '',
      args: [count],
    );
  }

  /// `Move {count} folders?`
  String titleMoveFolders(int count) {
    return Intl.message(
      'Move $count folders?',
      name: 'titleMoveFolders',
      desc: '',
      args: [count],
    );
  }

  /// `{folders}\nto folders under {to}.`
  String messageMoveFoldersTo(String folders, String to) {
    return Intl.message(
      '$folders\nto folders under $to.',
      name: 'messageMoveFoldersTo',
      desc: '',
      args: [folders, to],
    );
  }

  /// `Move {count} selected ({size})`
  String btnMoveSelected(int count, String size) {
    return Intl.message(
      'Move $count selected ($size)',
      name: 'btnMoveSelected',
      desc: '',
      args: [count, size],
    );
  }

  /// `{count, plural, =1{1 version} other{{count} versions}}`
  String labelVersionCount(int count) {
    return Intl.plural(
      count,
      one: '1 version',
      other: '$count versions',
      name: 'labelVersionCount',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{1 folder} other{{count} folders}}`
  String labelFolderCount(int count) {
    return Intl.plural(
      count,
      one: '1 folder',
      other: '$count folders',
      name: 'labelFolderCount',
      desc: '',
      args: [count],
    );
  }

  /// `{count} used`
  String labelUsedCount(int count) {
    return Intl.message(
      '$count used',
      name: 'labelUsedCount',
      desc: '',
      args: [count],
    );
  }

  /// `Used by a project`
  String get labelUsedByProject {
    return Intl.message(
      'Used by a project',
      name: 'labelUsedByProject',
      desc: '',
      args: [],
    );
  }

  /// `Not used by any project`
  String get labelNotUsedByProject {
    return Intl.message(
      'Not used by any project',
      name: 'labelNotUsedByProject',
      desc: '',
      args: [],
    );
  }

  /// `Add your project folders in Settings to see which package versions your projects use.`
  String get messageAddProjectFoldersForUsage {
    return Intl.message(
      'Add your project folders in Settings to see which package versions your projects use.',
      name: 'messageAddProjectFoldersForUsage',
      desc: '',
      args: [],
    );
  }

  /// `and {count} more`
  String labelMoreEntries(int count) {
    return Intl.message(
      'and $count more',
      name: 'labelMoreEntries',
      desc: '',
      args: [count],
    );
  }

  /// `Nothing inside`
  String get labelEmptyFolder {
    return Intl.message(
      'Nothing inside',
      name: 'labelEmptyFolder',
      desc: '',
      args: [],
    );
  }

  /// `WSL distributions`
  String get titleWsl {
    return Intl.message(
      'WSL distributions',
      name: 'titleWsl',
      desc: '',
      args: [],
    );
  }

  /// `Moves the Linux disk with "wsl --manage --move" (WSL 2.3 or newer). The distro keeps working as before.`
  String get messageWsl {
    return Intl.message(
      'Moves the Linux disk with "wsl --manage --move" (WSL 2.3 or newer). The distro keeps working as before.',
      name: 'messageWsl',
      desc: '',
      args: [],
    );
  }

  /// `{path} · {size}`
  String labelWslDetails(Object path, Object size) {
    return Intl.message(
      '$path · $size',
      name: 'labelWslDetails',
      desc: '',
      args: [path, size],
    );
  }

  /// `To {path}`
  String messageToPath(Object path) {
    return Intl.message(
      'To $path',
      name: 'messageToPath',
      desc: '',
      args: [path],
    );
  }

  /// `WSL will be shut down.`
  String get messageWslShutdown {
    return Intl.message(
      'WSL will be shut down.',
      name: 'messageWslShutdown',
      desc: '',
      args: [],
    );
  }

  /// `All WSL distros and Docker Desktop are shut down while it moves. Save your work first.`
  String get messageWslMoveWarning {
    return Intl.message(
      'All WSL distros and Docker Desktop are shut down while it moves. Save your work first.',
      name: 'messageWslMoveWarning',
      desc: '',
      args: [],
    );
  }

  /// `{name} moved.`
  String messageWslMoved(Object name) {
    return Intl.message(
      '$name moved.',
      name: 'messageWslMoved',
      desc: '',
      args: [name],
    );
  }

  /// `{name} moved back.`
  String messageWslMovedBack(Object name) {
    return Intl.message(
      '$name moved back.',
      name: 'messageWslMovedBack',
      desc: '',
      args: [name],
    );
  }

  /// `Another move is still running.`
  String get errAnotherMove {
    return Intl.message(
      'Another move is still running.',
      name: 'errAnotherMove',
      desc: '',
      args: [],
    );
  }

  /// `Pick a target drive first.`
  String get errPickTargetFirst {
    return Intl.message(
      'Pick a target drive first.',
      name: 'errPickTargetFirst',
      desc: '',
      args: [],
    );
  }

  /// `System drive not found.`
  String get errSystemDriveNotFound {
    return Intl.message(
      'System drive not found.',
      name: 'errSystemDriveNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Moving {name}`
  String labelMovingName(Object name) {
    return Intl.message(
      'Moving $name',
      name: 'labelMovingName',
      desc: '',
      args: [name],
    );
  }

  /// `Moving WSL {name}`
  String labelMovingWsl(Object name) {
    return Intl.message(
      'Moving WSL $name',
      name: 'labelMovingWsl',
      desc: '',
      args: [name],
    );
  }

  /// `Moving back {path}`
  String labelMovingBack(Object path) {
    return Intl.message(
      'Moving back $path',
      name: 'labelMovingBack',
      desc: '',
      args: [path],
    );
  }

  /// `Activity`
  String get titleActivity {
    return Intl.message('Activity', name: 'titleActivity', desc: '', args: []);
  }

  /// `Open log file`
  String get btnOpenLogFile {
    return Intl.message(
      'Open log file',
      name: 'btnOpenLogFile',
      desc: '',
      args: [],
    );
  }

  /// `Every scan, cleanup, move and link is recorded here and in the log file, including earlier sessions.`
  String get messageActivityIntro {
    return Intl.message(
      'Every scan, cleanup, move and link is recorded here and in the log file, including earlier sessions.',
      name: 'messageActivityIntro',
      desc: '',
      args: [],
    );
  }

  /// `No activity yet.`
  String get messageNoActivity {
    return Intl.message(
      'No activity yet.',
      name: 'messageNoActivity',
      desc: '',
      args: [],
    );
  }

  /// `Settings`
  String get titleSettings {
    return Intl.message('Settings', name: 'titleSettings', desc: '', args: []);
  }

  /// `Scheduled cleanup`
  String get titleScheduledCleanup {
    return Intl.message(
      'Scheduled cleanup',
      name: 'titleScheduledCleanup',
      desc: '',
      args: [],
    );
  }

  /// `Runs in the background without opening a window. It only cleans temp files, crash dumps, browser caches and similar items that are always safe, never project folders, the {bin} or system commands.`
  String messageScheduledCleanup(String bin) {
    return Intl.message(
      'Runs in the background without opening a window. It only cleans temp files, crash dumps, browser caches and similar items that are always safe, never project folders, the $bin or system commands.',
      name: 'messageScheduledCleanup',
      desc: '',
      args: [bin],
    );
  }

  /// `Clean automatically`
  String get labelCleanAutomatically {
    return Intl.message(
      'Clean automatically',
      name: 'labelCleanAutomatically',
      desc: '',
      args: [],
    );
  }

  /// `Every`
  String get labelEvery {
    return Intl.message('Every', name: 'labelEvery', desc: '', args: []);
  }

  /// `Day`
  String get labelDay {
    return Intl.message('Day', name: 'labelDay', desc: '', args: []);
  }

  /// `Sunday`
  String get labelSunday {
    return Intl.message('Sunday', name: 'labelSunday', desc: '', args: []);
  }

  /// `at`
  String get labelAt {
    return Intl.message('at', name: 'labelAt', desc: '', args: []);
  }

  /// `Also clean package caches`
  String get labelAlsoCleanPackageCaches {
    return Intl.message(
      'Also clean package caches',
      name: 'labelAlsoCleanPackageCaches',
      desc: '',
      args: [],
    );
  }

  /// `npm, Yarn and pip caches, and Gradle/Maven files unused for months. They download again when needed.`
  String get messagePackageCaches {
    return Intl.message(
      'npm, Yarn and pip caches, and Gradle/Maven files unused for months. They download again when needed.',
      name: 'messagePackageCaches',
      desc: '',
      args: [],
    );
  }

  /// `Tip: open Pruno as administrator before saving so the schedule can also clean Windows temp files and update downloads.`
  String get messageAdminTip {
    return Intl.message(
      'Tip: open Pruno as administrator before saving so the schedule can also clean Windows temp files and update downloads.',
      name: 'messageAdminTip',
      desc: '',
      args: [],
    );
  }

  /// `Low disk space alert`
  String get titleLowSpaceAlert {
    return Intl.message(
      'Low disk space alert',
      name: 'titleLowSpaceAlert',
      desc: '',
      args: [],
    );
  }

  /// `Notify me when the system drive is low on space`
  String get labelNotifyLowSpace {
    return Intl.message(
      'Notify me when the system drive is low on space',
      name: 'labelNotifyLowSpace',
      desc: '',
      args: [],
    );
  }

  /// `Checked every hour; at most one alert every 12 hours.`
  String get messageLowSpaceCheck {
    return Intl.message(
      'Checked every hour; at most one alert every 12 hours.',
      name: 'messageLowSpaceCheck',
      desc: '',
      args: [],
    );
  }

  /// `Below`
  String get labelBelow {
    return Intl.message('Below', name: 'labelBelow', desc: '', args: []);
  }

  /// `{gb} GB`
  String labelGb(Object gb) {
    return Intl.message('$gb GB', name: 'labelGb', desc: '', args: [gb]);
  }

  /// `A folder counts as rarely used after`
  String get labelColdAfter {
    return Intl.message(
      'A folder counts as rarely used after',
      name: 'labelColdAfter',
      desc: '',
      args: [],
    );
  }

  /// `{days} days`
  String labelDays(Object days) {
    return Intl.message(
      '$days days',
      name: 'labelDays',
      desc: '',
      args: [days],
    );
  }

  /// `Exclusions`
  String get titleExclusions {
    return Intl.message(
      'Exclusions',
      name: 'titleExclusions',
      desc: '',
      args: [],
    );
  }

  /// `Add folder`
  String get btnAddFolder {
    return Intl.message('Add folder', name: 'btnAddFolder', desc: '', args: []);
  }

  /// `Pruno never cleans, moves or offers to delete these folders or anything inside them. Changes apply immediately.`
  String get messageExclusions {
    return Intl.message(
      'Pruno never cleans, moves or offers to delete these folders or anything inside them. Changes apply immediately.',
      name: 'messageExclusions',
      desc: '',
      args: [],
    );
  }

  /// `No exclusions.`
  String get messageNoExclusions {
    return Intl.message(
      'No exclusions.',
      name: 'messageNoExclusions',
      desc: '',
      args: [],
    );
  }

  /// `Saving…`
  String get labelSaving {
    return Intl.message('Saving…', name: 'labelSaving', desc: '', args: []);
  }

  /// `Running…`
  String get labelRunning {
    return Intl.message('Running…', name: 'labelRunning', desc: '', args: []);
  }

  /// `Run scheduled cleanup now`
  String get btnRunScheduledNow {
    return Intl.message(
      'Run scheduled cleanup now',
      name: 'btnRunScheduledNow',
      desc: '',
      args: [],
    );
  }

  /// `Saved`
  String get messageSaved {
    return Intl.message('Saved', name: 'messageSaved', desc: '', args: []);
  }

  /// `Saved, but scheduling failed: {error}`
  String messageSavedScheduleFailed(Object error) {
    return Intl.message(
      'Saved, but scheduling failed: $error',
      name: 'messageSavedScheduleFailed',
      desc: '',
      args: [error],
    );
  }

  /// `Scheduled cleanup freed {size}`
  String messageScheduledFreed(Object size) {
    return Intl.message(
      'Scheduled cleanup freed $size',
      name: 'messageScheduledFreed',
      desc: '',
      args: [size],
    );
  }

  /// `Low disk space`
  String get titleLowDiskSpace {
    return Intl.message(
      'Low disk space',
      name: 'titleLowDiskSpace',
      desc: '',
      args: [],
    );
  }

  /// `Could not list the folder: {error}`
  String errListFolder(Object error) {
    return Intl.message(
      'Could not list the folder: $error',
      name: 'errListFolder',
      desc: '',
      args: [error],
    );
  }

  /// `Deleted {name}: {size} freed`
  String messageDeletedEntry(Object name, Object size) {
    return Intl.message(
      'Deleted $name: $size freed',
      name: 'messageDeletedEntry',
      desc: '',
      args: [name, size],
    );
  }

  /// `Deleted {name}: {size} freed; {failed} files were in use or locked`
  String messageDeletedEntryPartly(Object name, Object size, Object failed) {
    return Intl.message(
      'Deleted $name: $size freed; $failed files were in use or locked',
      name: 'messageDeletedEntryPartly',
      desc: '',
      args: [name, size, failed],
    );
  }

  /// `Could not delete: {error}`
  String errDeleteFailed(Object error) {
    return Intl.message(
      'Could not delete: $error',
      name: 'errDeleteFailed',
      desc: '',
      args: [error],
    );
  }

  /// `Delete {name}?`
  String titleDeleteName(Object name) {
    return Intl.message(
      'Delete $name?',
      name: 'titleDeleteName',
      desc: '',
      args: [name],
    );
  }

  /// `{size} at {path} is deleted permanently, not moved to the {bin}. Dry run does not apply.`
  String messageDeleteEntry(Object size, Object path, String bin) {
    return Intl.message(
      '$size at $path is deleted permanently, not moved to the $bin. Dry run does not apply.',
      name: 'messageDeleteEntry',
      desc: '',
      args: [size, path, bin],
    );
  }

  /// `Parts you unticked inside it are kept.`
  String get messageDeleteKeepsKept {
    return Intl.message(
      'Parts you unticked inside it are kept.',
      name: 'messageDeleteKeepsKept',
      desc: '',
      args: [],
    );
  }

  /// `The folder itself stays; what is inside it is deleted.`
  String get messageDeleteItemContents {
    return Intl.message(
      'The folder itself stays; what is inside it is deleted.',
      name: 'messageDeleteItemContents',
      desc: '',
      args: [],
    );
  }

  /// `Delete now`
  String get btnDeleteNow {
    return Intl.message('Delete now', name: 'btnDeleteNow', desc: '', args: []);
  }

  /// `Show what is inside`
  String get btnShowContents {
    return Intl.message(
      'Show what is inside',
      name: 'btnShowContents',
      desc: '',
      args: [],
    );
  }

  /// `Hide contents`
  String get btnHideContents {
    return Intl.message(
      'Hide contents',
      name: 'btnHideContents',
      desc: '',
      args: [],
    );
  }

  /// `Show all {count}`
  String btnShowAllEntries(int count) {
    return Intl.message(
      'Show all $count',
      name: 'btnShowAllEntries',
      desc: '',
      args: [count],
    );
  }

  /// `Sort by`
  String get labelSort {
    return Intl.message('Sort by', name: 'labelSort', desc: '', args: []);
  }

  /// `Size`
  String get labelSortSize {
    return Intl.message('Size', name: 'labelSortSize', desc: '', args: []);
  }

  /// `Oldest change first`
  String get labelSortChanged {
    return Intl.message(
      'Oldest change first',
      name: 'labelSortChanged',
      desc: '',
      args: [],
    );
  }

  /// `{selected} of {total}`
  String labelSizeOf(Object selected, Object total) {
    return Intl.message(
      '$selected of $total',
      name: 'labelSizeOf',
      desc: '',
      args: [selected, total],
    );
  }

  /// `{count, plural, =1{1 file} other{{count} files}}`
  String labelFiles(int count) {
    return Intl.plural(
      count,
      one: '1 file',
      other: '$count files',
      name: 'labelFiles',
      desc: '',
      args: [count],
    );
  }

  /// `Changed today`
  String get labelChangedToday {
    return Intl.message(
      'Changed today',
      name: 'labelChangedToday',
      desc: '',
      args: [],
    );
  }

  /// `Changed {count, plural, =1{1 day} other{{count} days}} ago`
  String labelChangedDaysAgo(int count) {
    return Intl.message(
      'Changed ${Intl.plural(count, one: '1 day', other: '$count days')} ago',
      name: 'labelChangedDaysAgo',
      desc: '',
      args: [count],
    );
  }

  /// `Changed {count, plural, =1{1 month} other{{count} months}} ago`
  String labelChangedMonthsAgo(int count) {
    return Intl.message(
      'Changed ${Intl.plural(count, one: '1 month', other: '$count months')} ago',
      name: 'labelChangedMonthsAgo',
      desc: '',
      args: [count],
    );
  }

  /// `Changed {count, plural, =1{1 year} other{{count} years}} ago`
  String labelChangedYearsAgo(int count) {
    return Intl.message(
      'Changed ${Intl.plural(count, one: '1 year', other: '$count years')} ago',
      name: 'labelChangedYearsAgo',
      desc: '',
      args: [count],
    );
  }

  /// `Last changed {date}`
  String hintLastChanged(Object date) {
    return Intl.message(
      'Last changed $date',
      name: 'hintLastChanged',
      desc: '',
      args: [date],
    );
  }

  /// `Nothing to clean inside.`
  String get messageNothingInside {
    return Intl.message(
      'Nothing to clean inside.',
      name: 'messageNothingInside',
      desc: '',
      args: [],
    );
  }

  /// `By folder`
  String get labelByFolder {
    return Intl.message('By folder', name: 'labelByFolder', desc: '', args: []);
  }

  /// `All files`
  String get labelAllFiles {
    return Intl.message('All files', name: 'labelAllFiles', desc: '', args: []);
  }

  /// `protected`
  String get labelProtected {
    return Intl.message(
      'protected',
      name: 'labelProtected',
      desc: '',
      args: [],
    );
  }

  /// `Only the large files listed under {folder} are moved. The folder and its other files stay.`
  String messageTrashFolderFiles(Object folder) {
    return Intl.message(
      'Only the large files listed under $folder are moved. The folder and its other files stay.',
      name: 'messageTrashFolderFiles',
      desc: '',
      args: [folder],
    );
  }

  /// `{copies} copies · {size} each`
  String labelCopiesEach(int copies, Object size) {
    return Intl.message(
      '$copies copies · $size each',
      name: 'labelCopiesEach',
      desc: '',
      args: [copies, size],
    );
  }

  /// `oldest copy`
  String get labelOldestCopy {
    return Intl.message(
      'oldest copy',
      name: 'labelOldestCopy',
      desc: '',
      args: [],
    );
  }

  /// `Keep the oldest copy, move the others to the {bin}`
  String btnKeepOldestMoveRest(String bin) {
    return Intl.message(
      'Keep the oldest copy, move the others to the $bin',
      name: 'btnKeepOldestMoveRest',
      desc: '',
      args: [bin],
    );
  }

  /// `This copy stays: {path}`
  String messageKeepsCopy(Object path) {
    return Intl.message(
      'This copy stays: $path',
      name: 'messageKeepsCopy',
      desc: '',
      args: [path],
    );
  }

  /// `Links`
  String get titleLinks {
    return Intl.message('Links', name: 'titleLinks', desc: '', args: []);
  }

  /// `Make a folder or file open from another place. Pick what the link opens and where the link goes. Removing a link never touches what it opens.`
  String get messageLinksIntro {
    return Intl.message(
      'Make a folder or file open from another place. Pick what the link opens and where the link goes. Removing a link never touches what it opens.',
      name: 'messageLinksIntro',
      desc: '',
      args: [],
    );
  }

  /// `New link`
  String get titleNewLink {
    return Intl.message('New link', name: 'titleNewLink', desc: '', args: []);
  }

  /// `The link opens`
  String get labelLinkOpens {
    return Intl.message(
      'The link opens',
      name: 'labelLinkOpens',
      desc: '',
      args: [],
    );
  }

  /// `The link goes in`
  String get labelLinkGoesIn {
    return Intl.message(
      'The link goes in',
      name: 'labelLinkGoesIn',
      desc: '',
      args: [],
    );
  }

  /// `Link name`
  String get labelLinkName {
    return Intl.message('Link name', name: 'labelLinkName', desc: '', args: []);
  }

  /// `Choose the folder or file the link should open`
  String get hintChooseTarget {
    return Intl.message(
      'Choose the folder or file the link should open',
      name: 'hintChooseTarget',
      desc: '',
      args: [],
    );
  }

  /// `Choose the folder to put the link in, or a folder or file to replace`
  String get hintChooseLinkFolder {
    return Intl.message(
      'Choose the folder to put the link in, or a folder or file to replace',
      name: 'hintChooseLinkFolder',
      desc: '',
      args: [],
    );
  }

  /// `Folder…`
  String get btnPickFolder {
    return Intl.message('Folder…', name: 'btnPickFolder', desc: '', args: []);
  }

  /// `File…`
  String get btnPickFile {
    return Intl.message('File…', name: 'btnPickFile', desc: '', args: []);
  }

  /// `Replace a folder…`
  String get btnReplaceFolder {
    return Intl.message(
      'Replace a folder…',
      name: 'btnReplaceFolder',
      desc: '',
      args: [],
    );
  }

  /// `Replace a file…`
  String get btnReplaceFile {
    return Intl.message(
      'Replace a file…',
      name: 'btnReplaceFile',
      desc: '',
      args: [],
    );
  }

  /// `Replace existing…`
  String get btnReplaceExisting {
    return Intl.message(
      'Replace existing…',
      name: 'btnReplaceExisting',
      desc: '',
      args: [],
    );
  }

  /// `Create link`
  String get btnCreateLink {
    return Intl.message(
      'Create link',
      name: 'btnCreateLink',
      desc: '',
      args: [],
    );
  }

  /// `Hard link`
  String get labelHardLink {
    return Intl.message('Hard link', name: 'labelHardLink', desc: '', args: []);
  }

  /// `A second name for the same file. Needs no special rights, but only works on the same drive, and deleting the original leaves the hard link as the only copy.`
  String get hintHardLink {
    return Intl.message(
      'A second name for the same file. Needs no special rights, but only works on the same drive, and deleting the original leaves the hard link as the only copy.',
      name: 'hintHardLink',
      desc: '',
      args: [],
    );
  }

  /// `Opening {link} will open {target}.`
  String messageLinkPreview(String link, String target) {
    return Intl.message(
      'Opening $link will open $target.',
      name: 'messageLinkPreview',
      desc: '',
      args: [link, target],
    );
  }

  /// `{link} is already there. It will be moved to the {bin} and replaced by the link.`
  String messageLinkReplaces(String link, String bin) {
    return Intl.message(
      '$link is already there. It will be moved to the $bin and replaced by the link.',
      name: 'messageLinkReplaces',
      desc: '',
      args: [link, bin],
    );
  }

  /// `{link} is already a link. It will be pointed at the new target instead.`
  String messageLinkReplacesLink(String link) {
    return Intl.message(
      '$link is already a link. It will be pointed at the new target instead.',
      name: 'messageLinkReplacesLink',
      desc: '',
      args: [link],
    );
  }

  /// `The folder or file to open does not exist.`
  String get errLinkTargetMissing {
    return Intl.message(
      'The folder or file to open does not exist.',
      name: 'errLinkTargetMissing',
      desc: '',
      args: [],
    );
  }

  /// `The link and what it opens are the same place.`
  String get errLinkSamePath {
    return Intl.message(
      'The link and what it opens are the same place.',
      name: 'errLinkSamePath',
      desc: '',
      args: [],
    );
  }

  /// `The link can't go inside the folder it opens.`
  String get errLinkInsideTarget {
    return Intl.message(
      'The link can\'t go inside the folder it opens.',
      name: 'errLinkInsideTarget',
      desc: '',
      args: [],
    );
  }

  /// `What the link opens is inside what the link would replace.`
  String get errLinkTargetInside {
    return Intl.message(
      'What the link opens is inside what the link would replace.',
      name: 'errLinkTargetInside',
      desc: '',
      args: [],
    );
  }

  /// `Links can't be put in this protected location.`
  String get errLinkProtected {
    return Intl.message(
      'Links can\'t be put in this protected location.',
      name: 'errLinkProtected',
      desc: '',
      args: [],
    );
  }

  /// `This link already opens that folder or file.`
  String get errLinkAlreadyLinked {
    return Intl.message(
      'This link already opens that folder or file.',
      name: 'errLinkAlreadyLinked',
      desc: '',
      args: [],
    );
  }

  /// `Replace {name} with a link?`
  String titleReplaceWithLink(String name) {
    return Intl.message(
      'Replace $name with a link?',
      name: 'titleReplaceWithLink',
      desc: '',
      args: [name],
    );
  }

  /// `{link} will be moved to the {bin}, and a link to {target} will be put in its place.`
  String messageReplaceWithLink(String link, String target, String bin) {
    return Intl.message(
      '$link will be moved to the $bin, and a link to $target will be put in its place.',
      name: 'messageReplaceWithLink',
      desc: '',
      args: [link, target, bin],
    );
  }

  /// `Replace`
  String get btnReplaceWithLink {
    return Intl.message(
      'Replace',
      name: 'btnReplaceWithLink',
      desc: '',
      args: [],
    );
  }

  /// `Link created: {link}`
  String messageLinkCreated(String link) {
    return Intl.message(
      'Link created: $link',
      name: 'messageLinkCreated',
      desc: '',
      args: [link],
    );
  }

  /// `Could not make the link: {error}`
  String errLinkFailed(String error) {
    return Intl.message(
      'Could not make the link: $error',
      name: 'errLinkFailed',
      desc: '',
      args: [error],
    );
  }

  /// `Windows needs permission for file links`
  String get titleFileLinksNeedRights {
    return Intl.message(
      'Windows needs permission for file links',
      name: 'titleFileLinksNeedRights',
      desc: '',
      args: [],
    );
  }

  /// `Windows only lets programs make file links with Developer Mode on (Settings → System → For developers) or when running as administrator.`
  String get messageFileLinksNeedRights {
    return Intl.message(
      'Windows only lets programs make file links with Developer Mode on (Settings → System → For developers) or when running as administrator.',
      name: 'messageFileLinksNeedRights',
      desc: '',
      args: [],
    );
  }

  /// `A hard link works without that, because the file is on the same drive. Make a hard link instead?`
  String get messageFileLinksOfferHard {
    return Intl.message(
      'A hard link works without that, because the file is on the same drive. Make a hard link instead?',
      name: 'messageFileLinksOfferHard',
      desc: '',
      args: [],
    );
  }

  /// `Make a hard link`
  String get btnMakeHardLink {
    return Intl.message(
      'Make a hard link',
      name: 'btnMakeHardLink',
      desc: '',
      args: [],
    );
  }

  /// `Your links`
  String get titleYourLinks {
    return Intl.message(
      'Your links',
      name: 'titleYourLinks',
      desc: '',
      args: [],
    );
  }

  /// `Links you make show here.`
  String get messageNoLinks {
    return Intl.message(
      'Links you make show here.',
      name: 'messageNoLinks',
      desc: '',
      args: [],
    );
  }

  /// `Works`
  String get labelLinkWorks {
    return Intl.message('Works', name: 'labelLinkWorks', desc: '', args: []);
  }

  /// `Target missing`
  String get labelLinkTargetMissing {
    return Intl.message(
      'Target missing',
      name: 'labelLinkTargetMissing',
      desc: '',
      args: [],
    );
  }

  /// `Link missing`
  String get labelLinkMissing {
    return Intl.message(
      'Link missing',
      name: 'labelLinkMissing',
      desc: '',
      args: [],
    );
  }

  /// `Folder link`
  String get labelLinkKindFolder {
    return Intl.message(
      'Folder link',
      name: 'labelLinkKindFolder',
      desc: '',
      args: [],
    );
  }

  /// `File link`
  String get labelLinkKindFile {
    return Intl.message(
      'File link',
      name: 'labelLinkKindFile',
      desc: '',
      args: [],
    );
  }

  /// `Hard link`
  String get labelLinkKindHard {
    return Intl.message(
      'Hard link',
      name: 'labelLinkKindHard',
      desc: '',
      args: [],
    );
  }

  /// `Show the link in file manager`
  String get btnShowLink {
    return Intl.message(
      'Show the link in file manager',
      name: 'btnShowLink',
      desc: '',
      args: [],
    );
  }

  /// `Show what it opens in file manager`
  String get btnShowTarget {
    return Intl.message(
      'Show what it opens in file manager',
      name: 'btnShowTarget',
      desc: '',
      args: [],
    );
  }

  /// `Remove link`
  String get btnRemoveLink {
    return Intl.message(
      'Remove link',
      name: 'btnRemoveLink',
      desc: '',
      args: [],
    );
  }

  /// `Remove this link?`
  String get titleRemoveLink {
    return Intl.message(
      'Remove this link?',
      name: 'titleRemoveLink',
      desc: '',
      args: [],
    );
  }

  /// `Only the link {link} is removed. {target} stays as it is.`
  String messageRemoveLink(String link, String target) {
    return Intl.message(
      'Only the link $link is removed. $target stays as it is.',
      name: 'messageRemoveLink',
      desc: '',
      args: [link, target],
    );
  }

  /// `The hard link {link} is removed. {target} stays as it is.`
  String messageRemoveHardLink(String link, String target) {
    return Intl.message(
      'The hard link $link is removed. $target stays as it is.',
      name: 'messageRemoveHardLink',
      desc: '',
      args: [link, target],
    );
  }

  /// `Link removed: {link}`
  String messageLinkRemoved(String link) {
    return Intl.message(
      'Link removed: $link',
      name: 'messageLinkRemoved',
      desc: '',
      args: [link],
    );
  }

  /// `Make a link to this…`
  String get btnMakeLinkToThis {
    return Intl.message(
      'Make a link to this…',
      name: 'btnMakeLinkToThis',
      desc: '',
      args: [],
    );
  }

  /// `Replace with a link…`
  String get btnReplaceWithLinkMenu {
    return Intl.message(
      'Replace with a link…',
      name: 'btnReplaceWithLinkMenu',
      desc: '',
      args: [],
    );
  }

  /// `Now choose where the link to {name} goes.`
  String messageNowPickLinkLocation(String name) {
    return Intl.message(
      'Now choose where the link to $name goes.',
      name: 'messageNowPickLinkLocation',
      desc: '',
      args: [name],
    );
  }

  /// `Now choose what the link replacing {name} opens.`
  String messageNowPickLinkTarget(String name) {
    return Intl.message(
      'Now choose what the link replacing $name opens.',
      name: 'messageNowPickLinkTarget',
      desc: '',
      args: [name],
    );
  }

  /// `Project folders`
  String get titleProjectFolders {
    return Intl.message(
      'Project folders',
      name: 'titleProjectFolders',
      desc: '',
      args: [],
    );
  }

  /// `Add the folders your projects and workspaces live in, on any drive. Pruno reads the lock files in them (pubspec.lock, project.assets.json, gradle-wrapper.properties) to keep the package versions your projects use when it removes the rest.`
  String get messageProjectFolders {
    return Intl.message(
      'Add the folders your projects and workspaces live in, on any drive. Pruno reads the lock files in them (pubspec.lock, project.assets.json, gradle-wrapper.properties) to keep the package versions your projects use when it removes the rest.',
      name: 'messageProjectFolders',
      desc: '',
      args: [],
    );
  }

  /// `No project folders yet. Without them, Pruno can't tell which package versions are unused.`
  String get messageNoProjectFolders {
    return Intl.message(
      'No project folders yet. Without them, Pruno can\'t tell which package versions are unused.',
      name: 'messageNoProjectFolders',
      desc: '',
      args: [],
    );
  }

  /// `Add project folders`
  String get btnAddProjectFolders {
    return Intl.message(
      'Add project folders',
      name: 'btnAddProjectFolders',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 unused version} other{{count} unused versions}}`
  String labelUnusedVersions(int count) {
    return Intl.plural(
      count,
      one: '1 unused version',
      other: '$count unused versions',
      name: 'labelUnusedVersions',
      desc: '',
      args: [count],
    );
  }

  /// `Delete these versions`
  String get btnDeleteGroup {
    return Intl.message(
      'Delete these versions',
      name: 'btnDeleteGroup',
      desc: '',
      args: [],
    );
  }

  /// `Delete {count} versions of {name}?`
  String titleDeleteGroup(int count, String name) {
    return Intl.message(
      'Delete $count versions of $name?',
      name: 'titleDeleteGroup',
      desc: '',
      args: [count, name],
    );
  }

  /// `{size} in {count} folders is deleted for good. A project that needs one of these versions later downloads it again.`
  String messageDeleteGroup(String size, int count) {
    return Intl.message(
      '$size in $count folders is deleted for good. A project that needs one of these versions later downloads it again.',
      name: 'messageDeleteGroup',
      desc: '',
      args: [size, count],
    );
  }

  /// `All`
  String get labelActivityAll {
    return Intl.message('All', name: 'labelActivityAll', desc: '', args: []);
  }

  /// `Cleaning`
  String get labelActivityCleaning {
    return Intl.message(
      'Cleaning',
      name: 'labelActivityCleaning',
      desc: '',
      args: [],
    );
  }

  /// `Deleted and moved to the bin`
  String get labelActivityRemoved {
    return Intl.message(
      'Deleted and moved to the bin',
      name: 'labelActivityRemoved',
      desc: '',
      args: [],
    );
  }

  /// `Moves`
  String get labelActivityMoves {
    return Intl.message(
      'Moves',
      name: 'labelActivityMoves',
      desc: '',
      args: [],
    );
  }

  /// `Links`
  String get labelActivityLinks {
    return Intl.message(
      'Links',
      name: 'labelActivityLinks',
      desc: '',
      args: [],
    );
  }

  /// `Analysis`
  String get labelActivityAnalysis {
    return Intl.message(
      'Analysis',
      name: 'labelActivityAnalysis',
      desc: '',
      args: [],
    );
  }

  /// `Settings and schedule`
  String get labelActivitySettings {
    return Intl.message(
      'Settings and schedule',
      name: 'labelActivitySettings',
      desc: '',
      args: [],
    );
  }

  /// `Problems`
  String get labelActivityErrors {
    return Intl.message(
      'Problems',
      name: 'labelActivityErrors',
      desc: '',
      args: [],
    );
  }

  /// `Other`
  String get labelActivityOther {
    return Intl.message(
      'Other',
      name: 'labelActivityOther',
      desc: '',
      args: [],
    );
  }

  /// `Today`
  String get labelToday {
    return Intl.message('Today', name: 'labelToday', desc: '', args: []);
  }

  /// `Yesterday`
  String get labelYesterday {
    return Intl.message(
      'Yesterday',
      name: 'labelYesterday',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 entry} other{{count} entries}}`
  String labelEntryCount(int count) {
    return Intl.plural(
      count,
      one: '1 entry',
      other: '$count entries',
      name: 'labelEntryCount',
      desc: '',
      args: [count],
    );
  }

  /// `Newest first`
  String get labelNewestFirst {
    return Intl.message(
      'Newest first',
      name: 'labelNewestFirst',
      desc: '',
      args: [],
    );
  }

  /// `Oldest first`
  String get labelOldestFirst {
    return Intl.message(
      'Oldest first',
      name: 'labelOldestFirst',
      desc: '',
      args: [],
    );
  }

  /// `Search activity`
  String get hintSearchActivity {
    return Intl.message(
      'Search activity',
      name: 'hintSearchActivity',
      desc: '',
      args: [],
    );
  }

  /// `No entries match.`
  String get messageNoMatchingActivity {
    return Intl.message(
      'No entries match.',
      name: 'messageNoMatchingActivity',
      desc: '',
      args: [],
    );
  }

  /// `{path} is no longer there.`
  String messagePathGone(String path) {
    return Intl.message(
      '$path is no longer there.',
      name: 'messagePathGone',
      desc: '',
      args: [path],
    );
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<S> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[Locale.fromSubtags(languageCode: 'en')];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<S> load(Locale locale) => S.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
