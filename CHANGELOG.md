# Changelog

What changed in each Pruno release. The newest release comes first. Download the installer for any release from the [Releases page](https://github.com/Jemshi101/Pruno/releases).

The format follows [Keep a Changelog](https://keepachangelog.com/), and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.1.3] - 2026-12-31

### Added

- **Explore's space map has a detailed list beside it.** Open folders in place, level by level, without leaving the map, with sizes and "changed … ago" dates, and sort by size or oldest change.
  - A folder's date is when the newest file inside it changed. Hovering shows the full path and the exact date.
  - Tick rows and move them to the Recycle Bin (Trash on macOS and Linux) together, or use the button on any row. Ticking a folder covers everything inside it; protected locations can't be ticked.
  - The map and the list now share the width equally, so names and dates fit.
- **Activity is a detailed list.** Earlier sessions now load from the log file, not just what happened since Pruno opened.
  - Entries are grouped by day ("Today", "Yesterday", then dates). The newest day starts open, the others closed, and a day with problems shows how many.
  - Filter by kind: cleaning, deleted and moved to the bin, moves, links, analysis, settings and schedule, problems, each with a count. Search the text, and switch between newest and oldest first.
  - Each entry has an icon for its kind. Entries that name a folder or file have a "Show in file manager" button, which says so if the item is no longer there.

## [1.1.2] - 2026-12-31

### Added

- **Rarely used folders (Relocate) is a detailed list.** Open any folder to see what's inside, level by level, with sizes and "changed … ago" dates, and sort by size or oldest change.
  - Folders that sit side by side, like several Android NDK versions, are grouped together.
  - Versions of the same package in the pub, NuGet and Gradle caches are grouped by package. With project folders set in Settings, each version is marked "Used by a project" or "Not used by any project".
  - Tick folders, or a whole group, and move them all at once. Every row also has its own Move button. Ticking a folder covers everything inside it.
  - After a move, the list and the sizes of the folders that held it update right away.

## [1.1.1] - 2026-12-31

### Added

- **Old Linux kernels (Clean up).** On Ubuntu, kernels installed by earlier updates are listed one by one with their size and date, all unticked for you to review. The running kernel and the newest one are never listed. Ticked kernels are removed with `apt-get purge` after one password prompt, together with their modules and headers; headers still used by a kept kernel stay.

## [1.1.0] - 2026-12-31

### Added

- **macOS and Linux (beta).** Pruno now has packages for all three platforms: a DMG for Apple silicon and Intel Macs, and a .deb and an AppImage for Linux.
- **Drive details on macOS and Linux:** SSD or hard disk, health and file system for each drive, read from `diskutil` on macOS and `lsblk` (plus `smartctl` when installed) on Linux.
- **Trash on macOS and Linux:** measured and emptied on every selected drive, including the hidden Trash folders on external drives.
- **System cleanups with one password prompt.** On macOS and Linux, Pruno asks for your password once when a clean includes system items, instead of needing a restart as administrator.
- **New macOS cleanups:** app logs, system caches and logs, Time Machine local snapshots, Xcode archives, previews and simulator caches, unavailable simulators, and Homebrew old versions and downloads. Device support files now cover watchOS and tvOS too.
- **New Linux cleanups:** old system logs, the journal, apt, dnf and pacman package downloads, old snap revisions and unused Flatpak runtimes.
- **Full Disk Access (macOS).** The Drives page says when Pruno can't see every folder, and opens the right page in System Settings.
- **macOS menu bar:** About, Settings (⌘,), Hide and Quit, and ⌘1–⌘7 to switch pages.

### Changed

- **Moved caches reach desktop apps.** On macOS a LaunchAgent sets the moved caches' environment variables for the whole login session, and on Linux `~/.config/environment.d` does, so IDEs started from the Dock or launcher see them. Moved tool folders are now put on PATH too.
- **Scheduled cleanup** uses a LaunchAgent on macOS and a systemd user timer on Linux, which catch up on runs missed while the computer slept. Crontab lines from earlier versions are removed.
- **Move targets:** on macOS and Linux, exFAT, FAT and NTFS drives can no longer be picked, because moved tools would lose their permission to run.
- The app says Trash instead of Recycle Bin on macOS and Linux.
- A command cleanup's size now counts everything in the folders it frees, not only single files.

## [1.0.8] - 2026-12-31

### Added

- **Project folders (Settings).** Add the folders your projects and workspaces live in, on any drive. Pruno reads the lock files in them to know which package versions your projects use.
- **Unused package versions (Clean up).** New items remove only the versions in your caches that no project uses, and keep the rest:
  - **Flutter / Dart:** versions in the pub cache not listed in any `pubspec.lock`. Packages used by your Flutter SDK and by globally activated tools are always kept.
  - **NuGet:** versions not in any restored project's `obj/project.assets.json` or `packages.lock.json`.
  - **Gradle:** Gradle versions no project asks for in `gradle-wrapper.properties`.
- Versions are grouped by package: open a package to see each version with its size and date, untick any to keep it, or delete one package's unused versions at once after confirming.
- Versions downloaded in the last 30 days are listed but left unticked, in case something outside your project folders uses them. Each item says how many projects were checked, and lists Dart projects with no `pubspec.lock` so you can run `pub get` in them first.

### Changed

- **Emptying the whole pub cache** is now unticked by default, since unused package versions removes only what no project needs.
- **NuGet:** the download caches and the package folder are now separate items; the package folder is cleaned by unused versions.
- **Scheduled cleanup:** unused Gradle versions are now found from your project folders instead of "unused for 60 days", and are only removed once you have added project folders.

## [1.0.7] - 2026-12-30

### Fixed

- **Explore: the space map updates after replacing a folder with a link.** The replaced folder disappears from the map, and the sizes of the folders above it shrink to match, without analyzing the drive again. The folder you had open stays open.
- **Explore: folder sizes are now correct after moving something to the Recycle Bin.** Before, the item disappeared but the folders above it kept their old size, with a note that sizes would change. Large files and duplicates inside a removed folder now go from their lists too.

## [1.0.6] - 2026-12-29

### Added

- **Explore: links from the right-click menu.** Right-click (or long-press) a folder or file in the space map and choose **Make a link to this…** to start a link that opens it, or **Replace with a link…** to put a link in its place. Pruno opens the Links page with that part filled in and tells you what to choose next. Protected locations can't be replaced.

## [1.0.5] - 2026-12-23

### Added

- **Links: open a folder or file from another place.** A new Links page makes a link you choose: pick what the link opens (a folder or a file) and where the link goes. Several repositories can share one folder this way, for example a common SDK, models or assets folder.
- **Replace an existing folder or file with a link.** Pruno shows what will happen first; what was there goes to the Recycle Bin after you confirm, so it can be restored. An existing link is simply pointed at the new target.
- **Folder links** are directory junctions on Windows, which need no special rights; **file links** are symbolic links. Windows only allows file links with Developer Mode on or as administrator; when it refuses and both files are on the same drive, Pruno offers a hard link instead.
- **Your links** lists every link Pruno made, shows whether it still works (or whether its target or the link itself is missing), and opens either end in the file manager.
- **Removing a link only removes the link.** What it opens is never touched, and a hard link is kept if its original is gone, because it is then the only copy.
- Impossible links are refused with a reason: a missing target, a link inside the folder it opens, or a protected system location.

## [1.0.4] - 2026-12-23

### Added

- **Explore → Duplicates: the same detailed list.** Each group of identical files is a row showing its copies, size each and the space the extra copies take. Open or close a group with the arrow. Every copy shows its full path, when it last changed and which one is the oldest copy.
- **Tick a group** to select every copy except the one that stays (the oldest, or a copy in a protected location if there is one). A partly ticked group shows a dash.
- **A Recycle Bin button on every row.** A copy's row moves that copy; a group's row keeps one copy and moves the others, and the confirmation names the copy that stays. Each asks first.
- **Sort duplicates by size or by oldest change.**

### Fixed

- **Explore:** files ticked in Largest files are no longer moved to the Recycle Bin when you press Move to Recycle Bin on the Duplicates tab. Each tab now moves only what is ticked in its own list.
- **Explore → Duplicates:** the header no longer runs off the edge in smaller windows; it now uses two rows.

## [1.0.3] - 2026-12-23

### Added

- **Explore → Largest files: grouped by folder.** Large files are grouped under their folder, with each folder's total size, file count and when it last changed. Open a folder with the arrow to see its files, or tick the folder to select all of them. "All files" switches back to one flat list.
- **Last changed dates** on every large file, such as "Changed 3 years ago". Hover a row for the full path and exact date.
- **Sort by size or by oldest change** in Largest files, as in Clean up. Your choice is kept when you analyze again or switch drives.
- **A Recycle Bin button on every row.** A file row moves that file; a folder row moves only the large files listed under it, never the folder itself. Each asks first. Protected locations are greyed out.

## [1.0.2] - 2026-12-23

### Added

- **Clean up: choose exactly what goes.** Open any cache folder with the arrow and go down level by level, for example into `.gradle\caches\modules-2`. Every file and folder shows its size, its file count and when it last changed.
- **Keep what you need.** Untick any file or folder inside a cache to keep it. Cleaning leaves kept parts alone. Folders and caches that are partly ticked show a dash and the size that will be freed, such as "5.3 MB of 6.7 MB".
- **Delete single entries.** Every folder and file row has its own delete button. It asks first, showing the name, size, full path and the cache's warning (such as "Close Android Studio first"). These deletes are permanent: they skip the Recycle Bin and the dry-run switch.
- **Sort by size or by oldest change**, to bring stale versions to the top.
- **Last changed dates** on every cleanup item, such as "Changed 3 months ago". Hover a row for the exact date and time.

### Fixed

- **Explore:** the folder path above the space map no longer gets cut off when you go deep into folders. It wraps onto more lines; a single very long folder name is shortened, with the full path on hover.
- **Settings:** two changes saved at the same moment, such as two quick "Add folder" clicks under Exclusions, no longer overwrite each other or fail with a file error.

## [1.0.1] - 2026-12-23

### Fixed

- **Scheduled cleanup:** a scheduled run now finishes writing its activity log before it exits, so its log entries are no longer lost.

### Changed

- Pruno's code was reorganised internally (bloc architecture, all on-screen text in one strings file, separate development and production builds). Nothing should look or behave differently.

## [1.0.0] - 2026-12-21

The first release.

### Added

- **Drives:** see every drive with its free space, whether it is an SSD or a hard disk, and its health. Pick which drives to scan.
- **Clean up:** find what can be removed on the drives you pick, grouped by drive and category, each with a size and a risk label:
  - Windows junk: temp files, crash dumps, error reports, Windows Update downloads and the Delivery Optimization cache, plus (advanced, off by default) turning off hibernation and old WinSxS components.
  - Developer caches: npm, Yarn, pnpm, Flutter/Dart pub, Gradle, Maven, NuGet, pip, Android, VS Code, JetBrains IDEs and more, found even when an environment variable has moved them.
  - Browser caches, the Recycle Bin, and leftover build folders (`node_modules`, `build`, `.dart_tool`, ...) in old projects.
  - Compacting WSL and Docker disk files, which grow but never shrink on their own.
- **Safe by default:** dry run is on until you switch it off, real cleans ask first, protected folders (drive roots, Windows, Program Files, your profile) are never touched, links are never followed, and every action is written to the Activity log.
- **Explore:** a space map of any drive or folder, the largest files, and duplicate files, with everything removed going to the Recycle Bin.
- **Relocate:** move developer caches to another drive the proper way, by setting each tool's own environment variable, with a check after every move and a one-click "Move back". Also move whole folders (leaving a link behind) and WSL distributions, and find folders on the system drive that have not changed in months.
- **Settings:** scheduled cleanup (daily or weekly), a low disk space alert, and exclusions: folders Pruno never cleans or moves.
- **Installer** for Windows (`Pruno-Setup-<version>.exe`) that installs without admin rights.

[Unreleased]: https://github.com/Jemshi101/Pruno/compare/v1.1.3...HEAD
[1.1.3]: https://github.com/Jemshi101/Pruno/compare/v1.1.2...v1.1.3
[1.1.2]: https://github.com/Jemshi101/Pruno/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/Jemshi101/Pruno/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/Jemshi101/Pruno/compare/v1.0.8...v1.1.0
[1.0.8]: https://github.com/Jemshi101/Pruno/compare/v1.0.7...v1.0.8
[1.0.7]: https://github.com/Jemshi101/Pruno/compare/v1.0.6...v1.0.7
[1.0.6]: https://github.com/Jemshi101/Pruno/compare/v1.0.5...v1.0.6
[1.0.5]: https://github.com/Jemshi101/Pruno/compare/v1.0.4...v1.0.5
[1.0.4]: https://github.com/Jemshi101/Pruno/compare/v1.0.3...v1.0.4
[1.0.3]: https://github.com/Jemshi101/Pruno/compare/v1.0.2...v1.0.3
[1.0.2]: https://github.com/Jemshi101/Pruno/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/Jemshi101/Pruno/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/Jemshi101/Pruno/releases/tag/v1.0.0
