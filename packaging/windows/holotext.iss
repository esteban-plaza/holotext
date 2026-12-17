; Inno Setup 6 script for holotext.
;
; Driven from scripts/windows_package.ps1, which passes:
;   /DAppVersion=0.2.0 /DSourceDir=<stage> /DOutputDir=<dir> /DOutputBaseFilename=<name>
; The defaults below are only for running ISCC by hand.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\stage"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif
#ifndef OutputBaseFilename
  #define OutputBaseFilename "holotext-setup"
#endif

[Setup]
AppId={{5C7E2B1A-3D4F-4E8A-9B6C-1F2D3E4A5B6C}
AppName=Holotext
AppVersion={#AppVersion}
AppVerName=Holotext {#AppVersion}
AppPublisher=Esteban Plaza
AppPublisherURL=https://github.com/esteban-plaza/holotext
AppSupportURL=https://github.com/esteban-plaza/holotext
AppUpdatesURL=https://github.com/esteban-plaza/holotext
DefaultDirName={autopf}\holotext
DefaultGroupName=Holotext
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile=holotext.ico
UninstallDisplayIcon={app}\holotext.exe
UninstallDisplayName=Holotext
LicenseFile=..\..\LICENSE
WizardStyle=modern
Compression=lzma2/ultra64
SolidCompression=yes
ChangesAssociations=yes
MinVersion=10.0.17763

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Holotext"; Filename: "{app}\holotext.exe"
Name: "{autodesktop}\Holotext"; Filename: "{app}\holotext.exe"; Tasks: desktopicon

[Registry]
; ProgID for Markdown files. Registered as an "Open with" handler only: the
; default handler for each extension is left alone.
Root: HKA; Subkey: "Software\Classes\holotext.md"; ValueType: string; ValueName: ""; ValueData: "Markdown document"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\holotext.md\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\holotext.exe,0"
Root: HKA; Subkey: "Software\Classes\holotext.md\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\holotext.exe"" ""%1"""

Root: HKA; Subkey: "Software\Classes\.md\OpenWithProgids"; ValueType: string; ValueName: "holotext.md"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.markdown\OpenWithProgids"; ValueType: string; ValueName: "holotext.md"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mdown\OpenWithProgids"; ValueType: string; ValueName: "holotext.md"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mkd\OpenWithProgids"; ValueType: string; ValueName: "holotext.md"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mkdn\OpenWithProgids"; ValueType: string; ValueName: "holotext.md"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mdx\OpenWithProgids"; ValueType: string; ValueName: "holotext.md"; ValueData: ""; Flags: uninsdeletevalue

; PDF: also "Open with" only.
Root: HKA; Subkey: "Software\Classes\holotext.pdf"; ValueType: string; ValueName: ""; ValueData: "PDF document"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\holotext.pdf\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\holotext.exe,0"
Root: HKA; Subkey: "Software\Classes\holotext.pdf\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\holotext.exe"" ""%1"""
Root: HKA; Subkey: "Software\Classes\.pdf\OpenWithProgids"; ValueType: string; ValueName: "holotext.pdf"; ValueData: ""; Flags: uninsdeletevalue

; Lists the extensions Holotext handles, for the "Open with" dialog.
Root: HKA; Subkey: "Software\Classes\Applications\holotext.exe\SupportedTypes"; ValueType: string; ValueName: ".md"; ValueData: ""; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\holotext.exe\SupportedTypes"; ValueType: string; ValueName: ".markdown"; ValueData: ""; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\holotext.exe\SupportedTypes"; ValueType: string; ValueName: ".mdown"; ValueData: ""; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\holotext.exe\SupportedTypes"; ValueType: string; ValueName: ".mkd"; ValueData: ""; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\holotext.exe\SupportedTypes"; ValueType: string; ValueName: ".mkdn"; ValueData: ""; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\holotext.exe\SupportedTypes"; ValueType: string; ValueName: ".mdx"; ValueData: ""; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\holotext.exe\SupportedTypes"; ValueType: string; ValueName: ".pdf"; ValueData: ""; Flags: uninsdeletekey

[Run]
Filename: "{app}\holotext.exe"; Description: "{cm:LaunchProgram,holotext}"; Flags: nowait postinstall skipifsilent
