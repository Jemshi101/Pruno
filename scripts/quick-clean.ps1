<#
.SYNOPSIS
  Pruno quick clean: frees space on C: right now, before the app is installed.

.DESCRIPTION
  By default this is a DRY RUN: it only reports how much each item would free.
  Add -Apply to actually delete. Run from an elevated PowerShell for the
  system items (Windows temp, update cache, hibernation, WinSxS).

.EXAMPLE
  .\quick-clean.ps1                                   # report only
  .\quick-clean.ps1 -Apply                            # clean temp, caches and update leftovers
  .\quick-clean.ps1 -Apply -DevCaches                 # also npm/pub/Gradle/NuGet/pip caches
  .\quick-clean.ps1 -Apply -DisableHibernation -ComponentCleanup
#>
[CmdletBinding()]
param(
  [switch]$Apply,
  [switch]$DevCaches,
  [switch]$DisableHibernation,
  [switch]$ComponentCleanup
)

$ErrorActionPreference = 'SilentlyContinue'
$principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$script:total = 0

function Format-Size([long]$bytes) {
  if ($bytes -ge 1GB) { '{0:N2} GB' -f ($bytes / 1GB) }
  elseif ($bytes -ge 1MB) { '{0:N1} MB' -f ($bytes / 1MB) }
  else { '{0:N0} KB' -f ($bytes / 1KB) }
}

function Get-OldFiles([string]$path, [int]$olderThanDays) {
  $cutoff = (Get-Date).AddDays(-$olderThanDays)
  # -Attributes !ReparsePoint: never walk into junctions/symlinks.
  Get-ChildItem -LiteralPath $path -Recurse -Force -File -Attributes !ReparsePoint |
    Where-Object { $_.LastWriteTime -lt $cutoff }
}

function Clear-Folder {
  param([string]$Name, [string[]]$Paths, [int]$OlderThanDays = 0, [switch]$NeedsAdmin)
  if ($NeedsAdmin -and -not $isAdmin) { Write-Host ("  {0,-38} skipped (needs admin)" -f $Name) -ForegroundColor DarkYellow; return }
  $freed = 0
  foreach ($p in $Paths | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique) {
    $files = @(Get-OldFiles $p $OlderThanDays)
    $size = ($files | Measure-Object Length -Sum).Sum
    if ($Apply) {
      foreach ($f in $files) {
        try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $freed += $f.Length } catch { }
      }
      # Remove folders left empty (deepest first); the root itself stays.
      Get-ChildItem -LiteralPath $p -Recurse -Force -Directory -Attributes !ReparsePoint |
        Sort-Object { $_.FullName.Length } -Descending |
        Where-Object { -not (Get-ChildItem -LiteralPath $_.FullName -Force) } |
        Remove-Item -Force
    } else { $freed += $size }
  }
  $script:total += $freed
  Write-Host ("  {0,-38} {1}" -f $Name, (Format-Size $freed))
}

$drive = Get-PSDrive C
Write-Host "C: free before: $(Format-Size $drive.Free)" -ForegroundColor Cyan
Write-Host ($(if ($Apply) { 'Cleaning...' } else { 'DRY RUN - nothing will be deleted (add -Apply to clean)' })) -ForegroundColor Cyan
if (-not $isAdmin) { Write-Host 'Not elevated: system items are skipped. Re-run PowerShell as administrator for those.' -ForegroundColor DarkYellow }

Write-Host "`nSystem junk"
Clear-Folder 'Your temp files' @($env:TEMP) -OlderThanDays 1
Clear-Folder 'Windows temp files' @("$env:SystemRoot\Temp") -OlderThanDays 1 -NeedsAdmin
Clear-Folder 'Crash dumps' @("$env:LOCALAPPDATA\CrashDumps", "$env:SystemRoot\Minidump") -NeedsAdmin
Clear-Folder 'Error reports' @("$env:ProgramData\Microsoft\Windows\WER\ReportArchive", "$env:ProgramData\Microsoft\Windows\WER\ReportQueue") -NeedsAdmin

Write-Host "`nWindows Update"
if ($isAdmin -and $Apply) { Stop-Service wuauserv, bits -Force }
Clear-Folder 'Update downloads' @("$env:SystemRoot\SoftwareDistribution\Download") -NeedsAdmin
Clear-Folder 'Delivery Optimization cache' @("$env:SystemRoot\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache") -NeedsAdmin
if ($isAdmin -and $Apply) { Start-Service wuauserv, bits }

if ($DevCaches) {
  Write-Host "`nDeveloper caches (re-downloaded on next build)"
  Clear-Folder 'npm cache' @($env:npm_config_cache, "$env:LOCALAPPDATA\npm-cache")
  Clear-Folder 'Yarn cache' @($env:YARN_CACHE_FOLDER, "$env:LOCALAPPDATA\Yarn\Cache")
  Clear-Folder 'Flutter/Dart pub cache' @($env:PUB_CACHE, "$env:LOCALAPPDATA\Pub\Cache")
  Clear-Folder 'Gradle caches' @("$env:USERPROFILE\.gradle\caches", "$env:USERPROFILE\.gradle\daemon")
  Clear-Folder 'Gradle wrapper (unused 60d)' @("$env:USERPROFILE\.gradle\wrapper\dists") -OlderThanDays 60
  Clear-Folder 'NuGet caches' @($env:NUGET_PACKAGES, "$env:USERPROFILE\.nuget\packages", "$env:LOCALAPPDATA\NuGet\v3-cache")
  Clear-Folder 'pip cache' @("$env:LOCALAPPDATA\pip\Cache")
  if ($Apply) { Write-Host '  Tip: run "flutter pub get" / "npm install" in your active projects afterwards.' -ForegroundColor DarkGray }
}

if ($DisableHibernation) {
  Write-Host "`nHibernation"
  $hib = Get-Item -LiteralPath "$env:SystemDrive\hiberfil.sys" -Force
  if (-not $hib) { Write-Host '  already off' }
  elseif (-not $isAdmin) { Write-Host '  skipped (needs admin)' -ForegroundColor DarkYellow }
  else {
    if ($Apply) { powercfg /hibernate off }
    $script:total += $hib.Length
    Write-Host ("  {0,-38} {1}" -f 'hiberfil.sys', (Format-Size $hib.Length))
  }
}

if ($ComponentCleanup) {
  Write-Host "`nWinSxS component cleanup"
  if (-not $isAdmin) { Write-Host '  skipped (needs admin)' -ForegroundColor DarkYellow }
  elseif ($Apply) { Write-Host '  running DISM, this can take 10+ minutes...'; DISM.exe /Online /Cleanup-Image /StartComponentCleanup }
  else { Write-Host '  would run: DISM /Online /Cleanup-Image /StartComponentCleanup (size known only after)' }
}

Write-Host ''
if ($Apply) {
  $after = (Get-PSDrive C).Free
  Write-Host "C: free after: $(Format-Size $after)  (gained $(Format-Size ($after - $drive.Free)))" -ForegroundColor Green
} else {
  Write-Host "Would free about $(Format-Size $script:total). Re-run with -Apply to clean." -ForegroundColor Green
}
