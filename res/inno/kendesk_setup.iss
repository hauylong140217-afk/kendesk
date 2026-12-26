; KenDesk Windows Setup Installer (Inno Setup 6)
; Prompts for English or Vietnamese, configures KenDesk language automatically,
; installs to C:\Program Files\KenDesk, and enables background System Tray startup.

#define MyAppName "KenDesk"
#define MyAppVersion "1.5.5"
#define MyAppPublisher "KenDesk"
#define MyAppExeName "KenDesk.exe"

[Setup]
AppId={{8D6E4A2F-5C91-4B3E-9E12-7A4F2B6C91D0}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
OutputDir=..\..\SignOutput
OutputBaseFilename=KenDesk-Setup-{#MyAppVersion}-x86_64
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
ShowLanguageDialog=yes
UsePreviousLanguage=no

[Languages]
Name: "vietnamese"; MessagesFile: "Vietnamese.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
english.CreateDesktopIcon=Create a KenDesk Desktop shortcut
english.RunAtStartup=Run KenDesk automatically in background at Windows startup
english.LaunchKenDesk=Launch KenDesk now

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "autostart"; Description: "{cm:RunAtStartup}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\..\rustdesk\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Registry]
; Optional: open KenDesk automatically on Windows login only if user ticks this box
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "KenDesk"; ValueData: """{app}\{#MyAppExeName}"" --tray"; Flags: uninsdeletevalue; Tasks: autostart

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchKenDesk}"; Flags: nowait postinstall skipifsilent

[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var
  LangCode: String;
  LangFile: String;
begin
  if CurStep = ssPostInstall then
  begin
    if ActiveLanguage = 'vietnamese' then
      LangCode := 'vi'
    else
      LangCode := 'en';

    LangFile := ExpandConstant('{app}\lang.txt');
    SaveStringToFile(LangFile, LangCode, False);
  end;
end;
