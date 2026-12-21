; Inno Setup script for Pruno (https://jrsoftware.org/isinfo.php).
; Build the app first:   flutter build windows --release
; Then compile:          iscc /DAppVersion=1.0.0 installer\pruno.iss
; Output:                build\installer\Pruno-Setup-<version>.exe

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#define AppName "Pruno"
#define AppPublisher "BleuPhoenix"
#define AppExe "pruno.exe"
#define BuildDir "..\build\windows\x64\runner\Release"

[Setup]
; Never change AppId: Windows uses it to recognise upgrades.
AppId={{6FE578F6-5B80-4D16-BBCA-16201B98A596}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL=https://github.com/Jemshi101/Pruno
AppSupportURL=https://github.com/Jemshi101/Pruno/issues
; Installs for the current user without admin rights by default; the user
; can choose "all users" (needs admin) on the first page.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\{#AppExe}
OutputDir=..\build\installer
OutputBaseFilename=Pruno-Setup-{#AppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
; Remove the scheduled cleanup and low-space check Pruno may have created.
Filename: "schtasks.exe"; Parameters: "/Delete /TN ""\Pruno\Auto clean"" /F"; Flags: runhidden; RunOnceId: "DelAutoClean"
Filename: "schtasks.exe"; Parameters: "/Delete /TN ""\Pruno\Low space check"" /F"; Flags: runhidden; RunOnceId: "DelSpaceCheck"
