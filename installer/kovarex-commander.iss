; The Windows installer, built by release.yml with Inno Setup 6 (preinstalled on windows-2022 runners):
;   ISCC /DVersion=X /DNumericVersion=A.B.C /DSource=<folder with kovarex-commander.exe> /O<output> kovarex-commander.iss
; Installs into Program Files\kovarex commander and, as a task chosen by default, puts that folder on
; the system PATH; the uninstaller takes it off again. No Start menu entry yet: the program is a
; console view until the native UI lands, then it gets a shortcut.
#ifndef Version
  #error built by release.yml, which passes /DVersion, /DNumericVersion and /DSource
#endif

[Setup]
AppId={{9C4E1F7A-3B2D-4E8A-A6C1-5D7F0B2E9A43}
AppName=kovarex commander
AppVersion={#Version}
VersionInfoVersion={#NumericVersion}
AppPublisher=kovarex
AppPublisherURL=https://github.com/kovarex/kovarex_commander
DefaultDirName={autopf}\kovarex commander
DisableProgramGroupPage=yes
OutputBaseFilename=kovarex-commander-{#Version}-setup
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
ChangesEnvironment=yes
UninstallDisplayName=kovarex commander {#Version}
UninstallDisplayIcon={app}\kovarex-commander.exe

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Tasks]
Name: path; Description: "Add kovarex commander to the PATH (run kovarex-commander from any terminal)"

[Registry]
Root: HKLM; Subkey: "SYSTEM\CurrentControlSet\Control\Session Manager\Environment"; ValueType: expandsz; ValueName: "Path"; ValueData: "{olddata};{app}"; Tasks: path; Check: NotOnPath(ExpandConstant('{app}'))

[Code]
const
  EnvironmentKey = 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment';

function NotOnPath(Directory: string): Boolean;
var
  Path: string;
begin
  if not RegQueryStringValue(HKLM, EnvironmentKey, 'Path', Path) then
    Result := True
  else
    Result := Pos(';' + Uppercase(Directory) + ';', ';' + Uppercase(Path) + ';') = 0;
end;

procedure RemoveFromPath(Directory: string);
var
  Path: string;
  At: Integer;
begin
  if not RegQueryStringValue(HKLM, EnvironmentKey, 'Path', Path) then
    exit;
  At := Pos(';' + Uppercase(Directory) + ';', ';' + Uppercase(Path) + ';');
  if At = 0 then
    exit;
  // At is where ';Directory;' starts in ';' + Path + ';': the entry and one separator go.
  if At = 1 then
    Delete(Path, 1, Length(Directory) + 1)
  else
    Delete(Path, At - 1, Length(Directory) + 1);
  RegWriteExpandStringValue(HKLM, EnvironmentKey, 'Path', Path);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    RemoveFromPath(ExpandConstant('{app}'));
end;
