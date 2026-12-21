// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'en';

  static String m0(size) => "Clean ${size}";

  static String m1(size) => "Preview ${size}";

  static String m2(count) =>
      "${Intl.plural(count, one: 'Scan 1 drive', other: 'Scan ${count} drives')}";

  static String m3(error) => "Analysis failed: ${error}";

  static String m4(problem) => "Can\'t use that folder: ${problem}";

  static String m5(error) => "Cleaning failed: ${error}";

  static String m6(error) => "Duplicate search failed: ${error}";

  static String m7(name) =>
      "Every copy of ${name} is selected. Keep at least one copy of each file.";

  static String m8(error) => "Not moved: ${error}";

  static String m9(error) => "Could not read cache locations: ${error}";

  static String m10(error) => "Could not read drives: ${error}";

  static String m11(error) => "Scan failed: ${error}";

  static String m12(name, warning) => "• ${name}: ${warning}";

  static String m13(files, hashed, path) =>
      "Comparing files… ${files} files checked, ${hashed} hashed · ${path}";

  static String m14(envVar) => "Custom location (${envVar})";

  static String m15(days) => "${days} days";

  static String m16(name, copies, size) =>
      "${name} · ${copies} copies · ${size} each";

  static String m17(groups, size) =>
      "${groups} groups · ${size} in extra copies";

  static String m18(folder, date) => "${folder} · modified ${date}";

  static String m19(folder, date) => "${folder} · modified ${date} · protected";

  static String m20(size) => "${size} free";

  static String m21(free, total) => "${free} free of ${total}";

  static String m22(gb) => "${gb} GB";

  static String m23(size, date) => "${size} · last used ${date}";

  static String m24(files, size, path) =>
      "Measuring… ${files} files, ${size} · ${path}";

  static String m25(date) => "modified ${date}";

  static String m26(target, size) => "→ ${target} · ${size}";

  static String m27(path) => "Moving back ${path}";

  static String m28(name) => "Moving ${name}";

  static String m29(name) => "Moving WSL ${name}";

  static String m30(date) => "Oldest · modified ${date}";

  static String m31(count, size) => "${count} selected · ${size}";

  static String m32(path, size) => "${path} · ${size}";

  static String m33(root) => "Analyze ${root} to see what takes up space.";

  static String m34(name) => "${name} moved. Restart terminals and IDEs.";

  static String m35(envVar) =>
      "Steps: copy → check every file → set ${envVar} → remove the old copy. Nothing is removed if any step fails.";

  static String m36(envVar) =>
      "Steps: copy → check every file → set ${envVar} and update PATH → remove the old copy. Nothing is removed if any step fails.";

  static String m37(count) =>
      "${count} cleanups will run. This cannot be undone.";

  static String m38(programs) => "Close first: ${programs}.";

  static String m39(programs) => "Close: ${programs}.";

  static String m40(programs) =>
      "${programs}\n\nThey may be using the files. Close them and try again, or continue if you are sure they are idle.";

  static String m41(days) =>
      "Folders over 500 MB on the system drive with nothing used for ${days}+ days (change this in Settings).";

  static String m42(count) =>
      "${count} files were skipped because they are in use or need more rights. See Activity for details.";

  static String m43(root) =>
      "Find files over 1 MB with identical content in ${root}.";

  static String m44(from, to) => "From ${from}\nto ${to}";

  static String m45(from, to) => "From ${from}\nto a folder under ${to}.";

  static String m46(name) => "${name} moved back. Restart terminals and IDEs.";

  static String m47(name) => "Moved ${name}";

  static String m48(error) => "Saved, but scheduling failed: ${error}";

  static String m49(size) => "Scheduled cleanup freed ${size}";

  static String m50(path) => "To ${path}";

  static String m51(size) =>
      "${size} will be freed once the Recycle Bin is emptied. You can restore items from the Recycle Bin until then.";

  static String m52(count) => "Moved ${count} items to the Recycle Bin";

  static String m53(moved, failed) =>
      "Moved ${moved} items; ${failed} could not be moved (protected or in use, see Activity)";

  static String m54(envVar) =>
      "The files are copied back and checked, ${envVar} is restored, then the moved copy is removed.";

  static String m55(name) => "${name} moved.";

  static String m56(name) => "${name} moved back.";

  static String m57(size) => "Up to ${size} can be freed";

  static String m58(size) => "Delete ${size}?";

  static String m59(size) => "Dry run: ${size} would be freed";

  static String m60(size) => "${size} freed";

  static String m61(name) => "Move ${name} back?";

  static String m62(name) => "Move ${name}?";

  static String m63(name) => "Move ${name} to the Recycle Bin?";

  static String m64(count) => "Move ${count} items to the Recycle Bin?";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "btnAddFolder": MessageLookupByLibrary.simpleMessage("Add folder"),
    "btnAnalyze": MessageLookupByLibrary.simpleMessage("Analyze"),
    "btnAnalyzeAgain": MessageLookupByLibrary.simpleMessage("Analyze again"),
    "btnCancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "btnChooseFolder": MessageLookupByLibrary.simpleMessage("Choose folder…"),
    "btnCleanSize": m0,
    "btnClear": MessageLookupByLibrary.simpleMessage("Clear"),
    "btnContinueAnyway": MessageLookupByLibrary.simpleMessage(
      "Continue anyway",
    ),
    "btnDelete": MessageLookupByLibrary.simpleMessage("Delete"),
    "btnDiscard": MessageLookupByLibrary.simpleMessage("Discard"),
    "btnFind": MessageLookupByLibrary.simpleMessage("Find"),
    "btnFindDuplicates": MessageLookupByLibrary.simpleMessage(
      "Find duplicates",
    ),
    "btnGoToDrives": MessageLookupByLibrary.simpleMessage("Go to drives"),
    "btnMove": MessageLookupByLibrary.simpleMessage("Move"),
    "btnMoveAFolder": MessageLookupByLibrary.simpleMessage("Move a folder…"),
    "btnMoveBack": MessageLookupByLibrary.simpleMessage("Move back"),
    "btnMoveToAnotherDrive": MessageLookupByLibrary.simpleMessage(
      "Move to another drive…",
    ),
    "btnMoveToRecycleBin": MessageLookupByLibrary.simpleMessage(
      "Move to Recycle Bin",
    ),
    "btnOk": MessageLookupByLibrary.simpleMessage("OK"),
    "btnOpenFolder": MessageLookupByLibrary.simpleMessage("Open folder"),
    "btnOpenLogFile": MessageLookupByLibrary.simpleMessage("Open log file"),
    "btnPreviewSize": m1,
    "btnRefresh": MessageLookupByLibrary.simpleMessage("Refresh"),
    "btnRemove": MessageLookupByLibrary.simpleMessage("Remove"),
    "btnRestartAsAdmin": MessageLookupByLibrary.simpleMessage(
      "Restart as administrator",
    ),
    "btnRunScheduledNow": MessageLookupByLibrary.simpleMessage(
      "Run scheduled cleanup now",
    ),
    "btnSave": MessageLookupByLibrary.simpleMessage("Save"),
    "btnScanAgain": MessageLookupByLibrary.simpleMessage("Scan again"),
    "btnScanDrives": m2,
    "btnSearchAgain": MessageLookupByLibrary.simpleMessage("Search again"),
    "btnSelectAllButOldest": MessageLookupByLibrary.simpleMessage(
      "Select all but the oldest copy",
    ),
    "btnShowInFileManager": MessageLookupByLibrary.simpleMessage(
      "Show in file manager",
    ),
    "btnStart": MessageLookupByLibrary.simpleMessage("Start"),
    "btnTryAgain": MessageLookupByLibrary.simpleMessage("Try again"),
    "btnViewActivity": MessageLookupByLibrary.simpleMessage("View activity"),
    "errAnalysisFailed": m3,
    "errAnotherMove": MessageLookupByLibrary.simpleMessage(
      "Another move is still running.",
    ),
    "errCantUseFolder": m4,
    "errCleaningFailed": m5,
    "errDuplicateSearchFailed": m6,
    "errKeepOneCopy": m7,
    "errNotMoved": m8,
    "errPickTargetFirst": MessageLookupByLibrary.simpleMessage(
      "Pick a target drive first.",
    ),
    "errReadCaches": m9,
    "errReadDrives": m10,
    "errRestartAsAdmin": MessageLookupByLibrary.simpleMessage(
      "Could not restart as administrator.",
    ),
    "errScanFailed": m11,
    "errSystemDriveNotFound": MessageLookupByLibrary.simpleMessage(
      "System drive not found.",
    ),
    "labelADrive": MessageLookupByLibrary.simpleMessage("a drive"),
    "labelAlsoCleanPackageCaches": MessageLookupByLibrary.simpleMessage(
      "Also clean package caches",
    ),
    "labelAppName": MessageLookupByLibrary.simpleMessage("Pruno"),
    "labelAt": MessageLookupByLibrary.simpleMessage("at"),
    "labelBeforeYouContinue": MessageLookupByLibrary.simpleMessage(
      "Before you continue:",
    ),
    "labelBelow": MessageLookupByLibrary.simpleMessage("Below"),
    "labelBulletWarning": m12,
    "labelCleanAutomatically": MessageLookupByLibrary.simpleMessage(
      "Clean automatically",
    ),
    "labelColdAfter": MessageLookupByLibrary.simpleMessage(
      "A folder counts as rarely used after",
    ),
    "labelComparing": MessageLookupByLibrary.simpleMessage("Comparing files…"),
    "labelComparingProgress": m13,
    "labelCustomLocation": m14,
    "labelDay": MessageLookupByLibrary.simpleMessage("Day"),
    "labelDays": m15,
    "labelDefaultLocation": MessageLookupByLibrary.simpleMessage(
      "Default location",
    ),
    "labelDryRunOff": MessageLookupByLibrary.simpleMessage(
      "Dry run off: files will be deleted",
    ),
    "labelDryRunOn": MessageLookupByLibrary.simpleMessage(
      "Dry run: shows what would be removed, deletes nothing",
    ),
    "labelDuplicateGroup": m16,
    "labelDuplicateSummary": m17,
    "labelEvery": MessageLookupByLibrary.simpleMessage("Every"),
    "labelFileDetails": m18,
    "labelFileDetailsProtected": m19,
    "labelFree": m20,
    "labelFreeOf": m21,
    "labelGb": m22,
    "labelHdd": MessageLookupByLibrary.simpleMessage("HDD"),
    "labelHealthWarning": MessageLookupByLibrary.simpleMessage(
      "Health warning",
    ),
    "labelLastUsed": m23,
    "labelLeaveLink": MessageLookupByLibrary.simpleMessage(
      "Leave a link at the old location (recommended)",
    ),
    "labelLowFreeSpace": MessageLookupByLibrary.simpleMessage(
      "Less than 10% free",
    ),
    "labelMeasuring": MessageLookupByLibrary.simpleMessage("Measuring…"),
    "labelMeasuringProgress": m24,
    "labelModified": m25,
    "labelMovedByPruno": MessageLookupByLibrary.simpleMessage("Moved by Pruno"),
    "labelMovedTo": m26,
    "labelMovingBack": m27,
    "labelMovingName": m28,
    "labelMovingWsl": m29,
    "labelNavActivity": MessageLookupByLibrary.simpleMessage("Activity"),
    "labelNavCleanUp": MessageLookupByLibrary.simpleMessage("Clean up"),
    "labelNavDrives": MessageLookupByLibrary.simpleMessage("Drives"),
    "labelNavExplore": MessageLookupByLibrary.simpleMessage("Explore"),
    "labelNavRelocate": MessageLookupByLibrary.simpleMessage("Relocate"),
    "labelNavSettings": MessageLookupByLibrary.simpleMessage("Settings"),
    "labelNotFound": MessageLookupByLibrary.simpleMessage("Not found"),
    "labelNotifyLowSpace": MessageLookupByLibrary.simpleMessage(
      "Notify me when the system drive is low on space",
    ),
    "labelOldestModified": m30,
    "labelProtectedLocation": MessageLookupByLibrary.simpleMessage(
      "Protected system location",
    ),
    "labelRemovable": MessageLookupByLibrary.simpleMessage("Removable"),
    "labelRiskAdvanced": MessageLookupByLibrary.simpleMessage("Advanced"),
    "labelRiskModerate": MessageLookupByLibrary.simpleMessage("Re-downloads"),
    "labelRiskSafe": MessageLookupByLibrary.simpleMessage("Safe"),
    "labelRunning": MessageLookupByLibrary.simpleMessage("Running…"),
    "labelSaving": MessageLookupByLibrary.simpleMessage("Saving…"),
    "labelSelectedSize": m31,
    "labelSizeUnknown": MessageLookupByLibrary.simpleMessage("Unknown"),
    "labelSizesChange": MessageLookupByLibrary.simpleMessage(
      "Sizes change after Analyze again",
    ),
    "labelSlowerOnHdd": MessageLookupByLibrary.simpleMessage("Slower on HDD"),
    "labelSsd": MessageLookupByLibrary.simpleMessage("SSD"),
    "labelStarting": MessageLookupByLibrary.simpleMessage("Starting…"),
    "labelSunday": MessageLookupByLibrary.simpleMessage("Sunday"),
    "labelSystem": MessageLookupByLibrary.simpleMessage("System"),
    "labelSystemDrive": MessageLookupByLibrary.simpleMessage("System drive"),
    "labelTabDuplicates": MessageLookupByLibrary.simpleMessage("Duplicates"),
    "labelTabLargestFiles": MessageLookupByLibrary.simpleMessage(
      "Largest files",
    ),
    "labelTabSpaceMap": MessageLookupByLibrary.simpleMessage("Space map"),
    "labelTickToRemove": MessageLookupByLibrary.simpleMessage(
      "Tick files to remove them",
    ),
    "labelUnhealthy": MessageLookupByLibrary.simpleMessage("Unhealthy"),
    "labelUnhealthyDisk": MessageLookupByLibrary.simpleMessage(
      "Unhealthy disk",
    ),
    "labelUnknownDrive": MessageLookupByLibrary.simpleMessage("Unknown drive"),
    "labelWslDetails": m32,
    "messageActivityIntro": MessageLookupByLibrary.simpleMessage(
      "Every scan and cleanup is recorded here and in the log file.",
    ),
    "messageAdminNeeded": MessageLookupByLibrary.simpleMessage(
      "Windows temp files, update downloads, hibernation and WinSxS are skipped until you restart as administrator.",
    ),
    "messageAdminTip": MessageLookupByLibrary.simpleMessage(
      "Tip: open Pruno as administrator before saving so the schedule can also clean Windows temp files and update downloads.",
    ),
    "messageAllCleaned": MessageLookupByLibrary.simpleMessage(
      "All selected items were cleaned.",
    ),
    "messageAnalyzeRoot": m33,
    "messageCacheMoved": m34,
    "messageCacheSteps": m35,
    "messageCacheStepsPath": m36,
    "messageCleanupsWillRun": m37,
    "messageCloseFirst": m38,
    "messageCloseProcesses": m39,
    "messageClosePrograms": m40,
    "messageColdFolders": m41,
    "messageDevCaches": MessageLookupByLibrary.simpleMessage(
      "Moved the proper way: the files are copied, then the tool\'s environment variable points to the new folder.",
    ),
    "messageDrivesIntro": MessageLookupByLibrary.simpleMessage(
      "Pick the drives to scan. Nothing is deleted until you review the results.",
    ),
    "messageExclusions": MessageLookupByLibrary.simpleMessage(
      "Pruno never cleans, moves or offers to delete these folders or anything inside them. Changes apply immediately.",
    ),
    "messageExploreIntro": MessageLookupByLibrary.simpleMessage(
      "See what takes up space, find big and duplicate files, and move them to the Recycle Bin.",
    ),
    "messageFilesSkipped": m42,
    "messageFindDuplicatesIn": m43,
    "messageFolderMovedBack": MessageLookupByLibrary.simpleMessage(
      "Folder moved back.",
    ),
    "messageFolderSteps": MessageLookupByLibrary.simpleMessage(
      "Steps: copy → check every file → remove the original. If any file is in use, nothing is removed.",
    ),
    "messageFromTo": m44,
    "messageFromToUnder": m45,
    "messageHddSlower": MessageLookupByLibrary.simpleMessage(
      "⚠ The target is a hard disk: builds that use this cache will be slower.",
    ),
    "messageKeepOpen": MessageLookupByLibrary.simpleMessage(
      "Please keep Pruno open until this finishes.",
    ),
    "messageLeaveLink": MessageLookupByLibrary.simpleMessage(
      "Shortcuts, scripts and apps that use the old path keep working.",
    ),
    "messageLinkReplaced": MessageLookupByLibrary.simpleMessage(
      "The link is replaced by the real folder again.",
    ),
    "messageLowSpaceCheck": MessageLookupByLibrary.simpleMessage(
      "Checked every hour; at most one alert every 12 hours.",
    ),
    "messageMeasuringLarge": MessageLookupByLibrary.simpleMessage(
      "Measuring… large drives can take a few minutes.",
    ),
    "messageMovedBack": m46,
    "messageMovedFolders": MessageLookupByLibrary.simpleMessage(
      "Old projects, installers, media… A link is left behind so existing paths keep working.",
    ),
    "messageMovedName": m47,
    "messageNoActivity": MessageLookupByLibrary.simpleMessage(
      "No activity yet.",
    ),
    "messageNoDuplicates": MessageLookupByLibrary.simpleMessage(
      "No duplicates found.",
    ),
    "messageNoExclusions": MessageLookupByLibrary.simpleMessage(
      "No exclusions.",
    ),
    "messageNoFoldersMoved": MessageLookupByLibrary.simpleMessage(
      "No folders moved yet. You can also right-click a folder in Explore → Space map.",
    ),
    "messageNoLargeFiles": MessageLookupByLibrary.simpleMessage(
      "No files over 10 MB.",
    ),
    "messageNoTarget": MessageLookupByLibrary.simpleMessage(
      "No target picked yet.",
    ),
    "messageNothingDeleted": MessageLookupByLibrary.simpleMessage(
      "Nothing was deleted. Turn off dry run to clean.",
    ),
    "messageNothingFound": MessageLookupByLibrary.simpleMessage(
      "Nothing found.",
    ),
    "messageNothingToClean": MessageLookupByLibrary.simpleMessage(
      "Nothing to clean.",
    ),
    "messagePackageCaches": MessageLookupByLibrary.simpleMessage(
      "npm, Yarn and pip caches, and Gradle/Maven files unused for months. They download again when needed.",
    ),
    "messagePickTargetFirst": MessageLookupByLibrary.simpleMessage(
      "Pick a target drive on the Relocate page first.",
    ),
    "messageRelocateIntro": MessageLookupByLibrary.simpleMessage(
      "Free the system drive by moving developer caches and rarely used folders to another drive. Every move is copied, checked, and can be moved back.",
    ),
    "messageRestartTools": MessageLookupByLibrary.simpleMessage(
      "Restart terminals and IDEs afterwards so they see the new location.",
    ),
    "messageReviewResults": MessageLookupByLibrary.simpleMessage(
      "Review what is selected, then clean. Expand an item to see its folders.",
    ),
    "messageRunAnalyzeFirst": MessageLookupByLibrary.simpleMessage(
      "Run Analyze on the Space map tab to list the largest files.",
    ),
    "messageSaved": MessageLookupByLibrary.simpleMessage("Saved"),
    "messageSavedScheduleFailed": m48,
    "messageScanToSeeResults": MessageLookupByLibrary.simpleMessage(
      "Scan your drives to see what can be cleaned.",
    ),
    "messageScheduledCleanup": MessageLookupByLibrary.simpleMessage(
      "Runs in the background without opening a window. It only cleans temp files, crash dumps, browser caches and similar items that are always safe, never project folders, the Recycle Bin or system commands.",
    ),
    "messageScheduledFreed": m49,
    "messageSearchingCold": MessageLookupByLibrary.simpleMessage(
      "Searching… this reads every folder on the drive.",
    ),
    "messageTargetDrive": MessageLookupByLibrary.simpleMessage(
      "Where moved data goes. A folder named Pruno is used on that drive.",
    ),
    "messageToPath": m50,
    "messageTrashInfo": m51,
    "messageTrashed": m52,
    "messageTrashedPartly": m53,
    "messageUndoCache": m54,
    "messageWsl": MessageLookupByLibrary.simpleMessage(
      "Moves the Linux disk with \"wsl --manage --move\" (WSL 2.3 or newer). The distro keeps working as before.",
    ),
    "messageWslMoveWarning": MessageLookupByLibrary.simpleMessage(
      "All WSL distros and Docker Desktop are shut down while it moves. Save your work first.",
    ),
    "messageWslMoved": m55,
    "messageWslMovedBack": m56,
    "messageWslShutdown": MessageLookupByLibrary.simpleMessage(
      "WSL will be shut down.",
    ),
    "titleActivity": MessageLookupByLibrary.simpleMessage("Activity"),
    "titleAdminNeeded": MessageLookupByLibrary.simpleMessage(
      "Some cleanups need administrator rights",
    ),
    "titleCanBeFreed": m57,
    "titleClosePrograms": MessageLookupByLibrary.simpleMessage(
      "Close these programs first",
    ),
    "titleColdFolders": MessageLookupByLibrary.simpleMessage(
      "Rarely used folders",
    ),
    "titleDeleteSize": m58,
    "titleDevCaches": MessageLookupByLibrary.simpleMessage("Developer caches"),
    "titleDrives": MessageLookupByLibrary.simpleMessage("Your drives"),
    "titleDryRunFreed": m59,
    "titleExclusions": MessageLookupByLibrary.simpleMessage("Exclusions"),
    "titleExplore": MessageLookupByLibrary.simpleMessage("Explore"),
    "titleFreed": m60,
    "titleLowDiskSpace": MessageLookupByLibrary.simpleMessage("Low disk space"),
    "titleLowSpaceAlert": MessageLookupByLibrary.simpleMessage(
      "Low disk space alert",
    ),
    "titleMoveBackName": m61,
    "titleMoveFolderBack": MessageLookupByLibrary.simpleMessage(
      "Move this folder back?",
    ),
    "titleMoveName": m62,
    "titleMovedFolders": MessageLookupByLibrary.simpleMessage("Moved folders"),
    "titleRelocate": MessageLookupByLibrary.simpleMessage(
      "Move to another drive",
    ),
    "titleScheduledCleanup": MessageLookupByLibrary.simpleMessage(
      "Scheduled cleanup",
    ),
    "titleSettings": MessageLookupByLibrary.simpleMessage("Settings"),
    "titleTargetDrive": MessageLookupByLibrary.simpleMessage("Target drive"),
    "titleTrashItem": m63,
    "titleTrashItems": m64,
    "titleWsl": MessageLookupByLibrary.simpleMessage("WSL distributions"),
  };
}
