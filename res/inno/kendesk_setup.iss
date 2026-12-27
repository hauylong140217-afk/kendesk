; KenDesk Windows Setup Installer (Inno Setup 6)
; Installs to %LocalAppData%\KenDesk (standalone user mode — avoids RustDesk Windows Service conflicts),
; prompts for English/Vietnamese and Install/Update mode, and cleans up any old Program Files / Service install.

#define MyAppName "KenDesk"
#define MyAppVersion "1.5.5"
#define MyAppPublisher "KenDesk"
#define MyAppExeName "KenDesk.exe"

[Setup]
AppId={{8D6E4A2F-5C91-4B3E-9E12-7A4F2B6C91D0}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={localappdata}\{#MyAppName}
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
CloseApplications=no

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
; Always update KenDesk.exe and Flutter UI data in both Install and Update modes
Source: "..\..\rustdesk\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\rustdesk\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs
; Install (Clean): copy all remaining files fresh after wiping the old folder
Source: "..\..\rustdesk\*"; Excludes: "{#MyAppExeName},data\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs; Check: IsCleanInstall
; Update: only add new/missing files, keep existing files intact
Source: "..\..\rustdesk\*"; Excludes: "{#MyAppExeName},data\*"; DestDir: "{app}"; Flags: onlyifdoesntexist recursesubdirs createallsubdirs; Check: IsUpdateMode

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Registry]
; Optional: open KenDesk automatically on Windows login only if user ticks this box
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "KenDesk"; ValueData: """{app}\{#MyAppExeName}"" --autostart"; Flags: uninsdeletevalue; Tasks: autostart

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchKenDesk}"; Flags: nowait postinstall skipifsilent runasoriginaluser

[Code]
var
  ModePage: TInputOptionWizardPage;

procedure KillRunningKenDesk();
var
  ResultCode: Integer;
begin
  // Stop and remove any leftover KenDesk/RustDesk Windows Service so it NEVER respawns in a loop
  Exec(ExpandConstant('{sys}\sc.exe'), 'stop KenDesk', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Exec(ExpandConstant('{sys}\sc.exe'), 'delete KenDesk', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Exec(ExpandConstant('{sys}\sc.exe'), 'stop RustDesk', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Exec(ExpandConstant('{sys}\sc.exe'), 'delete RustDesk', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  // Remove legacy Program Files uninstall registry key that triggers RustDesk Service mode
  RegDeleteKeyIncludingSubkeys(HKLM, 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\KenDesk');
  Sleep(400);
  Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM {#MyAppExeName} /T', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Sleep(600);
  // Remove legacy C:\Program Files\KenDesk folder so Rust is_installed() stays false (clean standalone mode)
  if DirExists(ExpandConstant('{pf}\{#MyAppName}')) then
    DelTree(ExpandConstant('{pf}\{#MyAppName}'), True, True, True);
end;

procedure InitializeWizard();
var
  TitleText, SubTitleText, DescText, InstallText, UpdateText: String;
begin
  if ActiveLanguage = 'vietnamese' then
  begin
    TitleText := 'Chọn chế độ cài đặt (Install / Update)';
    SubTitleText := 'Bạn muốn cài mới hoàn toàn hay chỉ cập nhật KenDesk?';
    DescText := 'Trình cài đặt sẽ tự động tắt KenDesk đang chạy nền và gỡ dịch vụ cũ trước khi cài đặt.';
    InstallText := 'Install (Cài mới) — Xóa sạch các file cũ trong thư mục rồi cài mới toàn bộ';
    UpdateText := 'Update (Cập nhật) — Chỉ cập nhật KenDesk.exe và thêm file mới (giữ file cũ)';
  end
  else
  begin
    TitleText := 'Select Setup Mode (Install / Update)';
    SubTitleText := 'Do you want a clean install or a quick update?';
    DescText := 'Setup will automatically stop any running KenDesk process and legacy service before continuing.';
    InstallText := 'Install — Delete old files in the folder first and install all fresh files';
    UpdateText := 'Update — Update KenDesk.exe and add missing files only';
  end;

  ModePage := CreateInputOptionPage(wpWelcome, TitleText, SubTitleText, DescText, True, False);
  ModePage.Add(InstallText);
  ModePage.Add(UpdateText);

  if FileExists(ExpandConstant('{localappdata}\{#MyAppName}\{#MyAppExeName}')) then
    ModePage.SelectedValueIndex := 1
  else
    ModePage.SelectedValueIndex := 0;
end;

function IsCleanInstall(): Boolean;
begin
  Result := (ModePage = nil) or (ModePage.SelectedValueIndex = 0);
end;

function IsUpdateMode(): Boolean;
begin
  Result := (ModePage <> nil) and (ModePage.SelectedValueIndex = 1);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  KillRunningKenDesk();
  Result := '';
end;

function InitializeUninstall(): Boolean;
begin
  KillRunningKenDesk();
  Result := True;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  LangCode: String;
  LangFile: String;
begin
  if CurStep = ssInstall then
  begin
    KillRunningKenDesk();
    if IsCleanInstall() and DirExists(ExpandConstant('{app}')) then
    begin
      DelTree(ExpandConstant('{app}'), False, True, True);
    end;
  end;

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