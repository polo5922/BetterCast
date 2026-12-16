; BetterCast Windows installer (Inno Setup 6).
; Build the app first, then compile from apps/bettercast:
;   flutter build windows --release
;   ISCC windows\installer\bettercast.iss /DAppVersion=1.0.0
; Output: build\installer\BetterCast-Setup-<version>.exe

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#define ReleaseDir "..\..\build\windows\x64\runner\Release"

[Setup]
; A copy that is slow to quit must not block an update.
CloseApplications=force
; The [Run] entry below reopens the app; Windows must not do it a second time.
RestartApplications=no
AppId={{6F2B8C1E-4D3A-4B7E-9A51-BE77C0A57CA5}
AppName=BetterCast
AppVersion={#AppVersion}
AppPublisher=BetterCast
AppPublisherURL=https://github.com/polo5922/BetterCast
DefaultDirName={autopf}\BetterCast
DefaultGroupName=BetterCast
DisableProgramGroupPage=yes
; Per-user install by default: no admin prompt.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\build\installer
OutputBaseFilename=BetterCast-Setup-{#AppVersion}
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\bettercast.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Excludes: "*.exp,*.lib,*.pdb"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\BetterCast"; Filename: "{app}\bettercast.exe"
Name: "{autodesktop}\BetterCast"; Filename: "{app}\bettercast.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\bettercast.exe"; Description: "{cm:LaunchProgram,BetterCast}"; Flags: nowait postinstall skipifsilent
; Silent update started by the app itself: open it again.
Filename: "{app}\bettercast.exe"; Flags: nowait runasoriginaluser; Check: IsAppUpdate

[Code]
function IsAppUpdate: Boolean;
begin
  Result := WizardSilent and (Pos('/RELAUNCH', UpperCase(GetCmdTail)) > 0);
end;
