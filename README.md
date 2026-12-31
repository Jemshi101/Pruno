<p align="center"><img src="assets/icon/pruno.png" width="96" alt="Pruno icon"></p>

# Pruno

[![Build](https://github.com/Jemshi101/Pruno/actions/workflows/build.yml/badge.svg)](https://github.com/Jemshi101/Pruno/actions/workflows/build.yml)

A Flutter desktop app for Windows, macOS and Linux that frees disk space safely:
scan → review → dry run → clean. macOS and Linux are in beta.

## Install

What changed in each release: [CHANGELOG.md](CHANGELOG.md).

Download from the latest [release](https://github.com/Jemshi101/Pruno/releases), or from the artifacts of a [Build run](https://github.com/Jemshi101/Pruno/actions/workflows/build.yml).

**Windows:** `Pruno-Setup-<version>.exe`
- It installs for your user without admin rights; choose "all users" on the first page to install to Program Files.
- Uninstalling also removes Pruno's scheduled tasks.
- The installer is not code-signed yet, so Windows SmartScreen may warn: click **More info → Run anyway**.

**macOS (beta):** `Pruno-<version>.dmg`, for Apple silicon and Intel Macs.
- Open the DMG and drag Pruno to Applications.
- The app is not signed or notarized (no Apple Developer account for now), so macOS blocks the first open. Open it once, then go to **System Settings → Privacy & Security** and click **Open Anyway**.
- Pruno then asks for **Full Disk Access** so it can see every folder. Without it, protected folders are skipped.

**Linux (beta, Ubuntu):** Ubuntu 22.04 and newer is the supported distribution.
- `sudo apt install ./pruno_<version>_amd64.deb`
- The AppImage (`Pruno-<version>-x86_64.AppImage`, `chmod +x` then run it) may work on other distributions, but only Ubuntu is tested and supported.

## Free space right now (Phase 1)

From PowerShell **as administrator** on Windows:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\quick-clean.ps1                          # dry run: shows what would be freed
.\scripts\quick-clean.ps1 -Apply                   # temp files + Windows Update leftovers
.\scripts\quick-clean.ps1 -Apply -DevCaches        # + npm / pub / Gradle / NuGet / pip caches
.\scripts\quick-clean.ps1 -Apply -DisableHibernation -ComponentCleanup
```

## Run the app

On Windows with Flutter installed (Visual Studio "Desktop development with C++" workload required):

```powershell
flutter pub get
flutter run -d windows -t lib/main_dev.dart              # development
flutter build windows --release -t lib/main_prod.dart    # production
```

There is no `lib/main.dart`: pick the entry point for the flavor (`main_dev.dart` or `main_prod.dart`), as in FlutterBase.

Use **Restart as administrator** in the app to unlock the system cleanups. On macOS and Linux, Pruno asks for your password once, when a clean includes system items.

On macOS or Linux: `flutter run -d macos -t lib/main_dev.dart` or `flutter run -d linux -t lib/main_dev.dart`. Linux builds need `clang cmake ninja-build pkg-config libgtk-3-dev libnotify-dev`.

## What it cleans

Rules live in `assets/rules/<os>.json`; add a cleanup by adding a JSON entry.

- **System junk:** user and Windows temp files (older than one day), crash dumps, error reports
- **Windows Update:** update downloads, the Delivery Optimization cache, and WinSxS via DISM (advanced, unselected by default)
- **Big system files:** turn off hibernation (advanced)
- **Developer caches:** npm, Yarn, pnpm prune, pub, Gradle (plus wrapper versions unused for 60 days), Android, Maven, NuGet, pip, VS Code, JetBrains/Android Studio, `docker system prune`
- **Browser caches:** Chrome, Edge, Firefox (all profiles)
- **Any selected drive:** the Recycle Bin, and leftover build folders (`node_modules`, `build`, `.dart_tool`, `target`, `bin/obj`, …). Build folders are only found next to a project marker file, and projects edited in the last 30 days are listed but left unselected.

- **Docker / WSL:** compacts WSL and Docker Desktop `.vhdx` disks, which grow but never shrink (needs admin, shuts WSL down)

**macOS:** app caches and logs, system caches and logs (password), Time Machine local snapshots (advanced, password), the Trash on every selected drive, Xcode DerivedData, device support files, archives (unselected), previews and simulator caches, unavailable simulators, Homebrew old versions and downloads, and the same developer caches as on Windows.

**Linux:** app caches, old system logs and the journal (password), apt / dnf / pacman package downloads, old snap revisions and unused Flatpak runtimes (password), old kernels listed for review (unticked, the running and newest are always kept; password), the Trash on every selected drive, and the same developer caches as on Windows.

## Explore (Phase 3)

- **Space map:** a treemap of any drive or folder. Click to drill in, right-click to show the item or move it to the Recycle Bin.
  - The list beside the map opens folders in place, level by level, with sizes and "changed … ago" dates (for a folder, when the newest file inside changed), sorted by size or oldest change.
  - Tick rows and move them to the Recycle Bin together, or use the button on any row. Ticking a folder covers everything inside it.
- **Largest files:** files over 10 MB, biggest first, with checkboxes to move them to the Recycle Bin
- **Duplicates:** files over 1 MB with identical content (matched by size, then a quick hash, then a full SHA-1). "Select all but the oldest copy" ticks every copy except the oldest, and Pruno refuses to remove the last remaining copy of a file.
- Everything here goes to the Recycle Bin, not straight to deletion, and Windows, Program Files, ProgramData and the pagefile are never offered.

## Relocate (Phase 4)

Move data off the system drive without breaking anything:

- **Target drive:** pick any drive except the system drive. Drives that are unhealthy or less than 10% free are blocked. Data goes into a `Pruno` folder there, or a folder you choose.
- **Developer caches:** pub, Gradle home, npm, Yarn, NuGet, pip, Android AVDs, cargo, rustup and the Go module cache. Each move is done the proper way:
  1. Check that the tool isn't running (Android Studio, `dart.exe`, Gradle daemons, …)
  2. Copy the cache, then check every file's size and the content of a sample
  3. Record the move (manifest in the app's support folder)
  4. Set the per-user environment variable (`HKCU\Environment` on Windows) and broadcast `WM_SETTINGCHANGE`; PATH entries such as `Pub\Cache\bin` are rewritten in place, with `%VAR%` entries preserved
  5. Run the tool's own check where one exists (e.g. `npm config get cache`); if it fails, everything is rolled back
  6. Remove the original, first renaming it aside to prove no file in it is in use
- **Folders:** move old projects or other folders (from here, or by right-clicking in Explore). By default a junction is left at the old path so shortcuts and scripts keep working. Protected locations (profile folders such as Downloads, Windows, Program Files) are refused.
- **Move back:** every move can be undone. The data is copied back and checked, and the environment variables and PATH are restored.
- Caches that slow builds on a hard disk (Gradle, pub, AVDs) are flagged when the target is an HDD.

- **Rarely used folders:** finds folders over 500 MB on the system drive where nothing has changed for 90+ days (configurable). It uses file modification times, because the search indexer and antivirus update access times constantly. Protected folders are never suggested, but their sub-folders can be.
  - Open any folder to see what's inside, level by level, with sizes and "changed … ago" dates, sorted by size or oldest change.
  - Folders side by side (like several NDK versions) are grouped, and so are the versions of one package in the pub, NuGet or Gradle caches. With project folders set in Settings, each version says whether a project uses it.
  - Tick folders and move them all at once, or use the Move button on any row.
- **WSL distributions:** moves a distro's disk with `wsl --manage <name> --move` (WSL 2.3+), and can move it back.

On macOS/Linux, variables are written to a managed block in `~/.profile` (and `~/.zshrc`/`~/.bashrc`) instead.

Caches that were moved with environment variables (`PUB_CACHE`, `GRADLE_USER_HOME`, …) are found where they actually are.

## Unused package versions

Developer caches keep every version of every package a project ever downloaded. Add your workspaces under **Settings → Project folders** (any number, on any drive); Pruno reads the lock files in them and offers to remove only the versions nothing uses:

| Cache | What counts as used |
|---|---|
| Flutter / Dart pub cache | `pubspec.lock` in your projects, plus your Flutter SDK and globally activated tools |
| NuGet packages | `obj/project.assets.json` and `packages.lock.json` |
| Gradle wrapper | `gradle-wrapper.properties` |

Versions downloaded in the last 30 days are left unticked. A project that needs a removed version later downloads it again (`pub get`, restore or build).

## Links

The Links page makes a folder or file open from another place, for example so several repositories share one SDK, models or assets folder.

- Pick what the link opens (a folder or file) and where the link goes. You can also pick an existing folder or file to replace: after you confirm, it goes to the Recycle Bin and the link takes its place.
- Folder links are directory junctions on Windows (no special rights needed) and symlinks on macOS/Linux. File links are symbolic links; Windows allows them only with Developer Mode or as administrator, so Pruno offers a hard link instead when both files are on the same drive.
- Your links shows each link Pruno made and whether it still works. Removing a link removes only the link, never what it opens.

## Automation (Settings)

- **Scheduled cleanup:** daily or weekly at a set hour. It runs Pruno with `--auto-clean` and no window, through Task Scheduler on Windows (`\Pruno\Auto clean`), a LaunchAgent on macOS (`~/Library/LaunchAgents/in.bleuphoenix.pruno.autoclean.plist`), and a systemd user timer on Linux (`pruno-autoclean.timer`, crontab where systemd isn't running).
  - Only rules marked safe for unattended use run: temp files, crash dumps and browser caches. If you opt in, npm/Yarn/pip caches and Gradle/Maven files unused for months are cleaned too.
  - It never runs commands and never touches the Recycle Bin, project folders, or caches that need IDEs closed.
  - If you save the schedule while Pruno runs as administrator, the task runs elevated and also cleans Windows temp files and update downloads.
- **Low disk space alert:** an hourly `--check-space` job shows a notification when the system drive drops below your threshold (at most once every 12 hours). Clicking the notification opens Pruno.
- **Run scheduled cleanup now** runs exactly what the scheduled task would, inside the app.

## Exclusions (Settings)

Add folders Pruno must never touch. They and everything inside them are skipped by cleanups (including scheduled ones), and they are never offered for the Recycle Bin, moving, or as rarely used folders.

## Safety

- Dry run is on by default, and a real clean asks for confirmation and shows each rule's warning first
- Links and junctions are never followed; only the link itself is removed
- A guard refuses to delete anything outside the rule's own folder, and anything that is (or contains) a drive root, Windows, Program Files, ProgramData, AppData or your profile folders
- Files that are locked or in use are skipped and counted
- Every action is logged (Activity tab → Open log file)
  - The Activity page shows earlier sessions too, grouped by day, with filters by kind (cleaning, deleted and moved to the bin, moves, links, analysis, settings, problems), search, and newest or oldest first. Entries that name a folder or file can show it in the file manager.

## Architecture

Pruno follows the FlutterBase conventions (clean architecture, layer-first folders, flutter_bloc):

```
lib/main_dev.dart, main_prod.dart   flavor entry points (config.dart holds the flavor)
lib/l10n/intl_en.arb                every UI string (keys prefixed title/label/message/btn/hint/err)
lib/generated/                      generated S class: dart run intl_utils:generate
lib/src/core/                       app setup (initApp), routes, Units/AppIcons constants, headless mode
lib/src/application/core/           BaseBloc (message / dialog / UI-event streams), BaseBlocState, ProcessState, bloc_provider.dart
lib/src/application/bloc/<feature>/ one bloc per page: home, drives, clean_up, explore, relocate, activity, settings
lib/src/data/core/                  repository_provider.dart: provide...() functions (no GetIt, no Riverpod)
lib/src/data/<area>/                repositories wrapping the engine:
                                    cleanup (rules, scanner, cleaner), fs (size/delete/duplicates, safety guard),
                                    platform (Windows / POSIX), relocation, settings, space, drives, activity
lib/src/presentation/<feature>/     pages (StatefulWidget + BaseState, BlocBuilder), _get widget methods
lib/src/presentation/core/          BaseState, theme (AppColors, TextStyles, themes)
lib/src/presentation/widgets/       shared widgets and openAppDialog
lib/src/utils/                      Guard, ErrorLogger (writes to the activity log), extensions
```

Code style: widget parts are `_getXxx(BuildContext context, …)` methods in depth-first order; spacing between widgets is padding on the next widget; sizes come from `Units`, colours from `AppColors`, text styles from `TextStyles`.

## Next

- Code signing for the Windows installer (removes the SmartScreen warning)
- Real-machine testing of the macOS build and on Ubuntu
- Later, maybe: signing and notarizing the macOS app (needs an Apple Developer account)

## Building and releasing

- Every push to `main` runs analysis and tests on Linux and Windows, then builds and packages all three platforms. The packages are uploaded as build artifacts:
  - Windows: `installer/pruno.iss` (Inno Setup) → `Pruno-Setup-<version>.exe`
  - macOS: `installer/macos/make-dmg.sh` → `Pruno-<version>.dmg` (universal)
  - Linux: `installer/linux/make-packages.sh` → `pruno_<version>_amd64.deb` and `Pruno-<version>-x86_64.AppImage` (built on Ubuntu 22.04 for older distributions)
- To publish a release:
  1. Move the notes under `## [Unreleased]` in [CHANGELOG.md](CHANGELOG.md) into a new `## [x.y.z] - YYYY-MM-DD` section, and add its compare link at the bottom.
  2. Bump `version:` in `pubspec.yaml` to the same `x.y.z`.
  3. Commit, then `git tag -a vx.y.z -m "Pruno x.y.z" && git push origin main vx.y.z`.

  The workflow builds the packages for all three platforms and publishes one release with all of them, and that version's changelog section as its notes (`tool/release-notes.sh`). It stops if the tag doesn't match the pubspec version or the changelog has no section for it.
- Local installer build on Windows: `flutter build windows --release -t lib/main_prod.dart`, then `iscc /DAppVersion=1.0.0 installer\pruno.iss`.
- Icons are generated by `flutter test tool/generate_icons_test.dart`.
