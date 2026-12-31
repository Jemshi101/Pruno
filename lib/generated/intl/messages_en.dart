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

  static String m1(bin) =>
      "Keep the oldest copy, move the others to the ${bin}";

  static String m2(bin) => "Move to ${bin}";

  static String m3(size) => "Preview ${size}";

  static String m4(count) =>
      "${Intl.plural(count, one: 'Scan 1 drive', other: 'Scan ${count} drives')}";

  static String m5(count) => "Show all ${count}";

  static String m6(error) => "Analysis failed: ${error}";

  static String m7(problem) => "Can\'t use that folder: ${problem}";

  static String m8(error) => "Cleaning failed: ${error}";

  static String m9(error) => "Could not delete: ${error}";

  static String m10(error) => "Duplicate search failed: ${error}";

  static String m11(name) =>
      "Every copy of ${name} is selected. Keep at least one copy of each file.";

  static String m12(error) => "Could not make the link: ${error}";

  static String m13(error) => "Could not list the folder: ${error}";

  static String m14(error) => "Not moved: ${error}";

  static String m15(error) => "Could not read cache locations: ${error}";

  static String m16(error) => "Could not read drives: ${error}";

  static String m17(error) => "Scan failed: ${error}";

  static String m18(date) => "Last changed ${date}";

  static String m19(name, warning) => "• ${name}: ${warning}";

  static String m20(count) =>
      "Changed ${Intl.plural(count, one: '1 day', other: '${count} days')} ago";

  static String m21(count) =>
      "Changed ${Intl.plural(count, one: '1 month', other: '${count} months')} ago";

  static String m22(count) =>
      "Changed ${Intl.plural(count, one: '1 year', other: '${count} years')} ago";

  static String m23(files, hashed, path) =>
      "Comparing files… ${files} files checked, ${hashed} hashed · ${path}";

  static String m24(copies, size) => "${copies} copies · ${size} each";

  static String m25(envVar) => "Custom location (${envVar})";

  static String m26(days) => "${days} days";

  static String m27(name, copies, size) =>
      "${name} · ${copies} copies · ${size} each";

  static String m28(groups, size) =>
      "${groups} groups · ${size} in extra copies";

  static String m29(folder, date) => "${folder} · modified ${date}";

  static String m30(folder, date) => "${folder} · modified ${date} · protected";

  static String m31(count) =>
      "${Intl.plural(count, one: '1 file', other: '${count} files')}";

  static String m32(size) => "${size} free";

  static String m33(free, total) => "${free} free of ${total}";

  static String m34(gb) => "${gb} GB";

  static String m35(size, date) => "${size} · last used ${date}";

  static String m36(files, size, path) =>
      "Measuring… ${files} files, ${size} · ${path}";

  static String m37(date) => "modified ${date}";

  static String m38(target, size) => "→ ${target} · ${size}";

  static String m39(path) => "Moving back ${path}";

  static String m40(name) => "Moving ${name}";

  static String m41(name) => "Moving WSL ${name}";

  static String m42(date) => "Oldest · modified ${date}";

  static String m43(count, size) => "${count} selected · ${size}";

  static String m44(selected, total) => "${selected} of ${total}";

  static String m45(count) =>
      "${Intl.plural(count, one: '1 unused version', other: '${count} unused versions')}";

  static String m46(path, size) => "${path} · ${size}";

  static String m47(root) => "Analyze ${root} to see what takes up space.";

  static String m48(name) => "${name} moved. Restart terminals and IDEs.";

  static String m49(envVar) =>
      "Steps: copy → check every file → set ${envVar} → remove the old copy. Nothing is removed if any step fails.";

  static String m50(envVar) =>
      "Steps: copy → check every file → set ${envVar} and update PATH → remove the old copy. Nothing is removed if any step fails.";

  static String m51(count) =>
      "${count} cleanups will run. This cannot be undone.";

  static String m52(programs) => "Close first: ${programs}.";

  static String m53(programs) => "Close: ${programs}.";

  static String m54(programs) =>
      "${programs}\n\nThey may be using the files. Close them and try again, or continue if you are sure they are idle.";

  static String m55(days) =>
      "Folders over 500 MB on the system drive with nothing used for ${days}+ days (change this in Settings).";

  static String m56(size, path, bin) =>
      "${size} at ${path} is deleted permanently, not moved to the ${bin}. Dry run does not apply.";

  static String m57(size, count) =>
      "${size} in ${count} folders is deleted for good. A project that needs one of these versions later downloads it again.";

  static String m58(name, size) => "Deleted ${name}: ${size} freed";

  static String m59(name, size, failed) =>
      "Deleted ${name}: ${size} freed; ${failed} files were in use or locked";

  static String m60(bin) =>
      "See what takes up space, find big and duplicate files, and move them to the ${bin}.";

  static String m61(count) =>
      "${count} files were skipped because they are in use or need more rights. See Activity for details.";

  static String m62(root) =>
      "Find files over 1 MB with identical content in ${root}.";

  static String m63(from, to) => "From ${from}\nto ${to}";

  static String m64(from, to) => "From ${from}\nto a folder under ${to}.";

  static String m65(path) => "This copy stays: ${path}";

  static String m66(link) => "Link created: ${link}";

  static String m67(link, target) => "Opening ${link} will open ${target}.";

  static String m68(link) => "Link removed: ${link}";

  static String m69(link, bin) =>
      "${link} is already there. It will be moved to the ${bin} and replaced by the link.";

  static String m70(link) =>
      "${link} is already a link. It will be pointed at the new target instead.";

  static String m71(name) => "${name} moved back. Restart terminals and IDEs.";

  static String m72(name) => "Moved ${name}";

  static String m73(name) => "Now choose where the link to ${name} goes.";

  static String m74(name) =>
      "Now choose what the link replacing ${name} opens.";

  static String m75(link, target) =>
      "The hard link ${link} is removed. ${target} stays as it is.";

  static String m76(link, target) =>
      "Only the link ${link} is removed. ${target} stays as it is.";

  static String m77(link, target, bin) =>
      "${link} will be moved to the ${bin}, and a link to ${target} will be put in its place.";

  static String m78(error) => "Saved, but scheduling failed: ${error}";

  static String m79(bin) =>
      "Runs in the background without opening a window. It only cleans temp files, crash dumps, browser caches and similar items that are always safe, never project folders, the ${bin} or system commands.";

  static String m80(size) => "Scheduled cleanup freed ${size}";

  static String m81(path) => "To ${path}";

  static String m82(folder) =>
      "Only the large files listed under ${folder} are moved. The folder and its other files stay.";

  static String m83(size, bin) =>
      "${size} will be freed once the ${bin} is emptied. You can restore items from the ${bin} until then.";

  static String m84(count, bin) => "Moved ${count} items to the ${bin}";

  static String m85(moved, failed) =>
      "Moved ${moved} items; ${failed} could not be moved (protected or in use, see Activity)";

  static String m86(envVar) =>
      "The files are copied back and checked, ${envVar} is restored, then the moved copy is removed.";

  static String m87(name) => "${name} moved.";

  static String m88(name) => "${name} moved back.";

  static String m89(size) => "Up to ${size} can be freed";

  static String m90(count, name) => "Delete ${count} versions of ${name}?";

  static String m91(name) => "Delete ${name}?";

  static String m92(size) => "Delete ${size}?";

  static String m93(size) => "Dry run: ${size} would be freed";

  static String m94(size) => "${size} freed";

  static String m95(name) => "Move ${name} back?";

  static String m96(name) => "Move ${name}?";

  static String m97(name) => "Replace ${name} with a link?";

  static String m98(name, bin) => "Move ${name} to the ${bin}?";

  static String m99(count, bin) => "Move ${count} items to the ${bin}?";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "btnAddFolder": MessageLookupByLibrary.simpleMessage("Add folder"),
    "btnAddProjectFolders": MessageLookupByLibrary.simpleMessage(
      "Add project folders",
    ),
    "btnAnalyze": MessageLookupByLibrary.simpleMessage("Analyze"),
    "btnAnalyzeAgain": MessageLookupByLibrary.simpleMessage("Analyze again"),
    "btnCancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "btnCheckAgain": MessageLookupByLibrary.simpleMessage("Check again"),
    "btnChooseFolder": MessageLookupByLibrary.simpleMessage("Choose folder…"),
    "btnCleanSize": m0,
    "btnClear": MessageLookupByLibrary.simpleMessage("Clear"),
    "btnContinueAnyway": MessageLookupByLibrary.simpleMessage(
      "Continue anyway",
    ),
    "btnCreateLink": MessageLookupByLibrary.simpleMessage("Create link"),
    "btnDelete": MessageLookupByLibrary.simpleMessage("Delete"),
    "btnDeleteGroup": MessageLookupByLibrary.simpleMessage(
      "Delete these versions",
    ),
    "btnDeleteNow": MessageLookupByLibrary.simpleMessage("Delete now"),
    "btnDiscard": MessageLookupByLibrary.simpleMessage("Discard"),
    "btnFind": MessageLookupByLibrary.simpleMessage("Find"),
    "btnFindDuplicates": MessageLookupByLibrary.simpleMessage(
      "Find duplicates",
    ),
    "btnGoToDrives": MessageLookupByLibrary.simpleMessage("Go to drives"),
    "btnHideContents": MessageLookupByLibrary.simpleMessage("Hide contents"),
    "btnKeepOldestMoveRest": m1,
    "btnMakeHardLink": MessageLookupByLibrary.simpleMessage("Make a hard link"),
    "btnMakeLinkToThis": MessageLookupByLibrary.simpleMessage(
      "Make a link to this…",
    ),
    "btnMove": MessageLookupByLibrary.simpleMessage("Move"),
    "btnMoveAFolder": MessageLookupByLibrary.simpleMessage("Move a folder…"),
    "btnMoveBack": MessageLookupByLibrary.simpleMessage("Move back"),
    "btnMoveToAnotherDrive": MessageLookupByLibrary.simpleMessage(
      "Move to another drive…",
    ),
    "btnMoveToRecycleBin": m2,
    "btnOk": MessageLookupByLibrary.simpleMessage("OK"),
    "btnOpenFolder": MessageLookupByLibrary.simpleMessage("Open folder"),
    "btnOpenLogFile": MessageLookupByLibrary.simpleMessage("Open log file"),
    "btnOpenSystemSettings": MessageLookupByLibrary.simpleMessage(
      "Open System Settings",
    ),
    "btnPickFile": MessageLookupByLibrary.simpleMessage("File…"),
    "btnPickFolder": MessageLookupByLibrary.simpleMessage("Folder…"),
    "btnPreviewSize": m3,
    "btnRefresh": MessageLookupByLibrary.simpleMessage("Refresh"),
    "btnRemove": MessageLookupByLibrary.simpleMessage("Remove"),
    "btnRemoveLink": MessageLookupByLibrary.simpleMessage("Remove link"),
    "btnReplaceExisting": MessageLookupByLibrary.simpleMessage(
      "Replace existing…",
    ),
    "btnReplaceFile": MessageLookupByLibrary.simpleMessage("Replace a file…"),
    "btnReplaceFolder": MessageLookupByLibrary.simpleMessage(
      "Replace a folder…",
    ),
    "btnReplaceWithLink": MessageLookupByLibrary.simpleMessage("Replace"),
    "btnReplaceWithLinkMenu": MessageLookupByLibrary.simpleMessage(
      "Replace with a link…",
    ),
    "btnRestartAsAdmin": MessageLookupByLibrary.simpleMessage(
      "Restart as administrator",
    ),
    "btnRunScheduledNow": MessageLookupByLibrary.simpleMessage(
      "Run scheduled cleanup now",
    ),
    "btnSave": MessageLookupByLibrary.simpleMessage("Save"),
    "btnScanAgain": MessageLookupByLibrary.simpleMessage("Scan again"),
    "btnScanDrives": m4,
    "btnSearchAgain": MessageLookupByLibrary.simpleMessage("Search again"),
    "btnSelectAllButOldest": MessageLookupByLibrary.simpleMessage(
      "Select all but the oldest copy",
    ),
    "btnShowAllEntries": m5,
    "btnShowContents": MessageLookupByLibrary.simpleMessage(
      "Show what is inside",
    ),
    "btnShowInFileManager": MessageLookupByLibrary.simpleMessage(
      "Show in file manager",
    ),
    "btnShowLink": MessageLookupByLibrary.simpleMessage(
      "Show the link in file manager",
    ),
    "btnShowTarget": MessageLookupByLibrary.simpleMessage(
      "Show what it opens in file manager",
    ),
    "btnStart": MessageLookupByLibrary.simpleMessage("Start"),
    "btnTryAgain": MessageLookupByLibrary.simpleMessage("Try again"),
    "btnViewActivity": MessageLookupByLibrary.simpleMessage("View activity"),
    "errAnalysisFailed": m6,
    "errAnotherMove": MessageLookupByLibrary.simpleMessage(
      "Another move is still running.",
    ),
    "errCantUseFolder": m7,
    "errCleaningFailed": m8,
    "errDeleteFailed": m9,
    "errDuplicateSearchFailed": m10,
    "errKeepOneCopy": m11,
    "errLinkAlreadyLinked": MessageLookupByLibrary.simpleMessage(
      "This link already opens that folder or file.",
    ),
    "errLinkFailed": m12,
    "errLinkInsideTarget": MessageLookupByLibrary.simpleMessage(
      "The link can\'t go inside the folder it opens.",
    ),
    "errLinkProtected": MessageLookupByLibrary.simpleMessage(
      "Links can\'t be put in this protected location.",
    ),
    "errLinkSamePath": MessageLookupByLibrary.simpleMessage(
      "The link and what it opens are the same place.",
    ),
    "errLinkTargetInside": MessageLookupByLibrary.simpleMessage(
      "What the link opens is inside what the link would replace.",
    ),
    "errLinkTargetMissing": MessageLookupByLibrary.simpleMessage(
      "The folder or file to open does not exist.",
    ),
    "errListFolder": m13,
    "errNotMoved": m14,
    "errPickTargetFirst": MessageLookupByLibrary.simpleMessage(
      "Pick a target drive first.",
    ),
    "errReadCaches": m15,
    "errReadDrives": m16,
    "errRestartAsAdmin": MessageLookupByLibrary.simpleMessage(
      "Could not restart as administrator.",
    ),
    "errScanFailed": m17,
    "errSystemDriveNotFound": MessageLookupByLibrary.simpleMessage(
      "System drive not found.",
    ),
    "hintChooseLinkFolder": MessageLookupByLibrary.simpleMessage(
      "Choose the folder to put the link in, or a folder or file to replace",
    ),
    "hintChooseTarget": MessageLookupByLibrary.simpleMessage(
      "Choose the folder or file the link should open",
    ),
    "hintHardLink": MessageLookupByLibrary.simpleMessage(
      "A second name for the same file. Needs no special rights, but only works on the same drive, and deleting the original leaves the hard link as the only copy.",
    ),
    "hintLastChanged": m18,
    "labelADrive": MessageLookupByLibrary.simpleMessage("a drive"),
    "labelAllFiles": MessageLookupByLibrary.simpleMessage("All files"),
    "labelAlsoCleanPackageCaches": MessageLookupByLibrary.simpleMessage(
      "Also clean package caches",
    ),
    "labelAppName": MessageLookupByLibrary.simpleMessage("Pruno"),
    "labelAt": MessageLookupByLibrary.simpleMessage("at"),
    "labelBeforeYouContinue": MessageLookupByLibrary.simpleMessage(
      "Before you continue:",
    ),
    "labelBelow": MessageLookupByLibrary.simpleMessage("Below"),
    "labelBulletWarning": m19,
    "labelByFolder": MessageLookupByLibrary.simpleMessage("By folder"),
    "labelChangedDaysAgo": m20,
    "labelChangedMonthsAgo": m21,
    "labelChangedToday": MessageLookupByLibrary.simpleMessage("Changed today"),
    "labelChangedYearsAgo": m22,
    "labelCleanAutomatically": MessageLookupByLibrary.simpleMessage(
      "Clean automatically",
    ),
    "labelColdAfter": MessageLookupByLibrary.simpleMessage(
      "A folder counts as rarely used after",
    ),
    "labelComparing": MessageLookupByLibrary.simpleMessage("Comparing files…"),
    "labelComparingProgress": m23,
    "labelCopiesEach": m24,
    "labelCustomLocation": m25,
    "labelDay": MessageLookupByLibrary.simpleMessage("Day"),
    "labelDays": m26,
    "labelDefaultLocation": MessageLookupByLibrary.simpleMessage(
      "Default location",
    ),
    "labelDryRunOff": MessageLookupByLibrary.simpleMessage(
      "Dry run off: files will be deleted",
    ),
    "labelDryRunOn": MessageLookupByLibrary.simpleMessage(
      "Dry run: shows what would be removed, deletes nothing",
    ),
    "labelDuplicateGroup": m27,
    "labelDuplicateSummary": m28,
    "labelEvery": MessageLookupByLibrary.simpleMessage("Every"),
    "labelFileDetails": m29,
    "labelFileDetailsProtected": m30,
    "labelFiles": m31,
    "labelFree": m32,
    "labelFreeOf": m33,
    "labelGb": m34,
    "labelHardLink": MessageLookupByLibrary.simpleMessage("Hard link"),
    "labelHdd": MessageLookupByLibrary.simpleMessage("HDD"),
    "labelHealthWarning": MessageLookupByLibrary.simpleMessage(
      "Health warning",
    ),
    "labelLastUsed": m35,
    "labelLeaveLink": MessageLookupByLibrary.simpleMessage(
      "Leave a link at the old location (recommended)",
    ),
    "labelLimitedFileSystem": MessageLookupByLibrary.simpleMessage(
      "exFAT, FAT and NTFS drives can’t keep file permissions",
    ),
    "labelLinkGoesIn": MessageLookupByLibrary.simpleMessage("The link goes in"),
    "labelLinkKindFile": MessageLookupByLibrary.simpleMessage("File link"),
    "labelLinkKindFolder": MessageLookupByLibrary.simpleMessage("Folder link"),
    "labelLinkKindHard": MessageLookupByLibrary.simpleMessage("Hard link"),
    "labelLinkMissing": MessageLookupByLibrary.simpleMessage("Link missing"),
    "labelLinkName": MessageLookupByLibrary.simpleMessage("Link name"),
    "labelLinkOpens": MessageLookupByLibrary.simpleMessage("The link opens"),
    "labelLinkTargetMissing": MessageLookupByLibrary.simpleMessage(
      "Target missing",
    ),
    "labelLinkWorks": MessageLookupByLibrary.simpleMessage("Works"),
    "labelLowFreeSpace": MessageLookupByLibrary.simpleMessage(
      "Less than 10% free",
    ),
    "labelMeasuring": MessageLookupByLibrary.simpleMessage("Measuring…"),
    "labelMeasuringProgress": m36,
    "labelModified": m37,
    "labelMovedByPruno": MessageLookupByLibrary.simpleMessage("Moved by Pruno"),
    "labelMovedTo": m38,
    "labelMovingBack": m39,
    "labelMovingName": m40,
    "labelMovingWsl": m41,
    "labelNavActivity": MessageLookupByLibrary.simpleMessage("Activity"),
    "labelNavCleanUp": MessageLookupByLibrary.simpleMessage("Clean up"),
    "labelNavDrives": MessageLookupByLibrary.simpleMessage("Drives"),
    "labelNavExplore": MessageLookupByLibrary.simpleMessage("Explore"),
    "labelNavLinks": MessageLookupByLibrary.simpleMessage("Links"),
    "labelNavRelocate": MessageLookupByLibrary.simpleMessage("Relocate"),
    "labelNavSettings": MessageLookupByLibrary.simpleMessage("Settings"),
    "labelNotFound": MessageLookupByLibrary.simpleMessage("Not found"),
    "labelNotifyLowSpace": MessageLookupByLibrary.simpleMessage(
      "Notify me when the system drive is low on space",
    ),
    "labelOldestCopy": MessageLookupByLibrary.simpleMessage("oldest copy"),
    "labelOldestModified": m42,
    "labelProtected": MessageLookupByLibrary.simpleMessage("protected"),
    "labelProtectedLocation": MessageLookupByLibrary.simpleMessage(
      "Protected system location",
    ),
    "labelRecycleBin": MessageLookupByLibrary.simpleMessage("Recycle Bin"),
    "labelRemovable": MessageLookupByLibrary.simpleMessage("Removable"),
    "labelRiskAdvanced": MessageLookupByLibrary.simpleMessage("Advanced"),
    "labelRiskModerate": MessageLookupByLibrary.simpleMessage("Re-downloads"),
    "labelRiskSafe": MessageLookupByLibrary.simpleMessage("Safe"),
    "labelRunning": MessageLookupByLibrary.simpleMessage("Running…"),
    "labelSaving": MessageLookupByLibrary.simpleMessage("Saving…"),
    "labelSelectedSize": m43,
    "labelSizeOf": m44,
    "labelSizeUnknown": MessageLookupByLibrary.simpleMessage("Unknown"),
    "labelSlowerOnHdd": MessageLookupByLibrary.simpleMessage("Slower on HDD"),
    "labelSort": MessageLookupByLibrary.simpleMessage("Sort by"),
    "labelSortChanged": MessageLookupByLibrary.simpleMessage(
      "Oldest change first",
    ),
    "labelSortSize": MessageLookupByLibrary.simpleMessage("Size"),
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
    "labelTrash": MessageLookupByLibrary.simpleMessage("Trash"),
    "labelUnhealthy": MessageLookupByLibrary.simpleMessage("Unhealthy"),
    "labelUnhealthyDisk": MessageLookupByLibrary.simpleMessage(
      "Unhealthy disk",
    ),
    "labelUnknownDrive": MessageLookupByLibrary.simpleMessage("Unknown drive"),
    "labelUnusedVersions": m45,
    "labelWslDetails": m46,
    "menuApp": MessageLookupByLibrary.simpleMessage("Pruno"),
    "menuGo": MessageLookupByLibrary.simpleMessage("Go"),
    "menuWindow": MessageLookupByLibrary.simpleMessage("Window"),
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
    "messageAnalyzeRoot": m47,
    "messageCacheMoved": m48,
    "messageCacheSteps": m49,
    "messageCacheStepsPath": m50,
    "messageCleanupsWillRun": m51,
    "messageCloseFirst": m52,
    "messageCloseProcesses": m53,
    "messageClosePrograms": m54,
    "messageColdFolders": m55,
    "messageDeleteEntry": m56,
    "messageDeleteGroup": m57,
    "messageDeleteItemContents": MessageLookupByLibrary.simpleMessage(
      "The folder itself stays; what is inside it is deleted.",
    ),
    "messageDeleteKeepsKept": MessageLookupByLibrary.simpleMessage(
      "Parts you unticked inside it are kept.",
    ),
    "messageDeletedEntry": m58,
    "messageDeletedEntryPartly": m59,
    "messageDevCaches": MessageLookupByLibrary.simpleMessage(
      "Moved the proper way: the files are copied, then the tool\'s environment variable points to the new folder.",
    ),
    "messageDrivesIntro": MessageLookupByLibrary.simpleMessage(
      "Pick the drives to scan. Nothing is deleted until you review the results.",
    ),
    "messageExclusions": MessageLookupByLibrary.simpleMessage(
      "Pruno never cleans, moves or offers to delete these folders or anything inside them. Changes apply immediately.",
    ),
    "messageExploreIntro": m60,
    "messageFileLinksNeedRights": MessageLookupByLibrary.simpleMessage(
      "Windows only lets programs make file links with Developer Mode on (Settings → System → For developers) or when running as administrator.",
    ),
    "messageFileLinksOfferHard": MessageLookupByLibrary.simpleMessage(
      "A hard link works without that, because the file is on the same drive. Make a hard link instead?",
    ),
    "messageFilesSkipped": m61,
    "messageFindDuplicatesIn": m62,
    "messageFolderMovedBack": MessageLookupByLibrary.simpleMessage(
      "Folder moved back.",
    ),
    "messageFolderSteps": MessageLookupByLibrary.simpleMessage(
      "Steps: copy → check every file → remove the original. If any file is in use, nothing is removed.",
    ),
    "messageFromTo": m63,
    "messageFromToUnder": m64,
    "messageFullDiskAccess": MessageLookupByLibrary.simpleMessage(
      "macOS keeps some folders, like Mail, Safari and other apps’ data, private until you give Pruno Full Disk Access. Until then those folders are skipped and their sizes are missing. Turn on Pruno in System Settings → Privacy & Security → Full Disk Access, then reopen Pruno.",
    ),
    "messageHddSlower": MessageLookupByLibrary.simpleMessage(
      "⚠ The target is a hard disk: builds that use this cache will be slower.",
    ),
    "messageKeepOpen": MessageLookupByLibrary.simpleMessage(
      "Please keep Pruno open until this finishes.",
    ),
    "messageKeepsCopy": m65,
    "messageLeaveLink": MessageLookupByLibrary.simpleMessage(
      "Shortcuts, scripts and apps that use the old path keep working.",
    ),
    "messageLinkCreated": m66,
    "messageLinkPreview": m67,
    "messageLinkRemoved": m68,
    "messageLinkReplaced": MessageLookupByLibrary.simpleMessage(
      "The link is replaced by the real folder again.",
    ),
    "messageLinkReplaces": m69,
    "messageLinkReplacesLink": m70,
    "messageLinksIntro": MessageLookupByLibrary.simpleMessage(
      "Make a folder or file open from another place. Pick what the link opens and where the link goes. Removing a link never touches what it opens.",
    ),
    "messageLowSpaceCheck": MessageLookupByLibrary.simpleMessage(
      "Checked every hour; at most one alert every 12 hours.",
    ),
    "messageMeasuringLarge": MessageLookupByLibrary.simpleMessage(
      "Measuring… large drives can take a few minutes.",
    ),
    "messageMovedBack": m71,
    "messageMovedFolders": MessageLookupByLibrary.simpleMessage(
      "Old projects, installers, media… A link is left behind so existing paths keep working.",
    ),
    "messageMovedName": m72,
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
    "messageNoLinks": MessageLookupByLibrary.simpleMessage(
      "Links you make show here.",
    ),
    "messageNoProjectFolders": MessageLookupByLibrary.simpleMessage(
      "No project folders yet. Without them, Pruno can\'t tell which package versions are unused.",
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
    "messageNothingInside": MessageLookupByLibrary.simpleMessage(
      "Nothing to clean inside.",
    ),
    "messageNothingToClean": MessageLookupByLibrary.simpleMessage(
      "Nothing to clean.",
    ),
    "messageNowPickLinkLocation": m73,
    "messageNowPickLinkTarget": m74,
    "messagePackageCaches": MessageLookupByLibrary.simpleMessage(
      "npm, Yarn and pip caches, and Gradle/Maven files unused for months. They download again when needed.",
    ),
    "messagePickTargetFirst": MessageLookupByLibrary.simpleMessage(
      "Pick a target drive on the Relocate page first.",
    ),
    "messageProjectFolders": MessageLookupByLibrary.simpleMessage(
      "Add the folders your projects and workspaces live in, on any drive. Pruno reads the lock files in them (pubspec.lock, project.assets.json, gradle-wrapper.properties) to keep the package versions your projects use when it removes the rest.",
    ),
    "messageRelocateIntro": MessageLookupByLibrary.simpleMessage(
      "Free the system drive by moving developer caches and rarely used folders to another drive. Every move is copied, checked, and can be moved back.",
    ),
    "messageRemoveHardLink": m75,
    "messageRemoveLink": m76,
    "messageReplaceWithLink": m77,
    "messageRestartTools": MessageLookupByLibrary.simpleMessage(
      "Restart terminals and IDEs afterwards so they see the new location.",
    ),
    "messageReviewResults": MessageLookupByLibrary.simpleMessage(
      "Review what is selected, then clean. Open a folder with the arrow to untick what you want to keep, or delete parts of it right away.",
    ),
    "messageRunAnalyzeFirst": MessageLookupByLibrary.simpleMessage(
      "Run Analyze on the Space map tab to list the largest files.",
    ),
    "messageSaved": MessageLookupByLibrary.simpleMessage("Saved"),
    "messageSavedScheduleFailed": m78,
    "messageScanToSeeResults": MessageLookupByLibrary.simpleMessage(
      "Scan your drives to see what can be cleaned.",
    ),
    "messageScheduledCleanup": m79,
    "messageScheduledFreed": m80,
    "messageSearchingCold": MessageLookupByLibrary.simpleMessage(
      "Searching… this reads every folder on the drive.",
    ),
    "messageTargetDrive": MessageLookupByLibrary.simpleMessage(
      "Where moved data goes. A folder named Pruno is used on that drive.",
    ),
    "messageToPath": m81,
    "messageTrashFolderFiles": m82,
    "messageTrashInfo": m83,
    "messageTrashed": m84,
    "messageTrashedPartly": m85,
    "messageUndoCache": m86,
    "messageWsl": MessageLookupByLibrary.simpleMessage(
      "Moves the Linux disk with \"wsl --manage --move\" (WSL 2.3 or newer). The distro keeps working as before.",
    ),
    "messageWslMoveWarning": MessageLookupByLibrary.simpleMessage(
      "All WSL distros and Docker Desktop are shut down while it moves. Save your work first.",
    ),
    "messageWslMoved": m87,
    "messageWslMovedBack": m88,
    "messageWslShutdown": MessageLookupByLibrary.simpleMessage(
      "WSL will be shut down.",
    ),
    "titleActivity": MessageLookupByLibrary.simpleMessage("Activity"),
    "titleAdminNeeded": MessageLookupByLibrary.simpleMessage(
      "Some cleanups need administrator rights",
    ),
    "titleCanBeFreed": m89,
    "titleClosePrograms": MessageLookupByLibrary.simpleMessage(
      "Close these programs first",
    ),
    "titleColdFolders": MessageLookupByLibrary.simpleMessage(
      "Rarely used folders",
    ),
    "titleDeleteGroup": m90,
    "titleDeleteName": m91,
    "titleDeleteSize": m92,
    "titleDevCaches": MessageLookupByLibrary.simpleMessage("Developer caches"),
    "titleDrives": MessageLookupByLibrary.simpleMessage("Your drives"),
    "titleDryRunFreed": m93,
    "titleExclusions": MessageLookupByLibrary.simpleMessage("Exclusions"),
    "titleExplore": MessageLookupByLibrary.simpleMessage("Explore"),
    "titleFileLinksNeedRights": MessageLookupByLibrary.simpleMessage(
      "Windows needs permission for file links",
    ),
    "titleFreed": m94,
    "titleFullDiskAccess": MessageLookupByLibrary.simpleMessage(
      "Pruno cannot see every folder yet",
    ),
    "titleLinks": MessageLookupByLibrary.simpleMessage("Links"),
    "titleLowDiskSpace": MessageLookupByLibrary.simpleMessage("Low disk space"),
    "titleLowSpaceAlert": MessageLookupByLibrary.simpleMessage(
      "Low disk space alert",
    ),
    "titleMoveBackName": m95,
    "titleMoveFolderBack": MessageLookupByLibrary.simpleMessage(
      "Move this folder back?",
    ),
    "titleMoveName": m96,
    "titleMovedFolders": MessageLookupByLibrary.simpleMessage("Moved folders"),
    "titleNewLink": MessageLookupByLibrary.simpleMessage("New link"),
    "titleProjectFolders": MessageLookupByLibrary.simpleMessage(
      "Project folders",
    ),
    "titleRelocate": MessageLookupByLibrary.simpleMessage(
      "Move to another drive",
    ),
    "titleRemoveLink": MessageLookupByLibrary.simpleMessage(
      "Remove this link?",
    ),
    "titleReplaceWithLink": m97,
    "titleScheduledCleanup": MessageLookupByLibrary.simpleMessage(
      "Scheduled cleanup",
    ),
    "titleSettings": MessageLookupByLibrary.simpleMessage("Settings"),
    "titleTargetDrive": MessageLookupByLibrary.simpleMessage("Target drive"),
    "titleTrashItem": m98,
    "titleTrashItems": m99,
    "titleWsl": MessageLookupByLibrary.simpleMessage("WSL distributions"),
    "titleYourLinks": MessageLookupByLibrary.simpleMessage("Your links"),
  };
}
