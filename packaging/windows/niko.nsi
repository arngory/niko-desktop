; Niko's installer for Windows (x64): the window, the service niko-daemon and naive's library into Program Files, the
; service installed by the daemon itself (`niko-daemon.exe service install`: LocalSystem, the installation's and the
; state's access control, the start with the system), the menu entry, the uninstaller.
;
; Built by build_installer.sh, which gives VERSION (1.2.3), SOURCE (the tree to install), OUTPUT and SIGN (the command
; that signs the uninstaller). NSIS 3.11 or newer: before it, an installer run as SYSTEM, as the daemon's InstallUpdate
; runs this one, took plug-ins from a directory another user could write in (CVE-2025-43715).
;
;   Niko-setup.exe /S          silent: exit code 0, or 2 where it did not install
;   uninstall.exe /S [/PURGE]  silent; /PURGE: every user's profiles, settings and keys as well
;
; The place is always Program Files\Niko: the daemon takes no installation an ordinary user can write in, so there is
; nothing to choose (and /D= is not taken).

Unicode true
ManifestDPIAware true
ManifestSupportedOS Win10
RequestExecutionLevel admin
SetCompressor /SOLID lzma
CRCCheck force

!include MUI2.nsh
!include x64.nsh
!include WinVer.nsh
!include LogicLib.nsh
!include FileFunc.nsh
!include WordFunc.nsh
!include Sections.nsh

!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Niko"

; the version the list of programs had when the installer began
Var VersionBefore

Name "Niko"
OutFile "${OUTPUT}"
BrandingText "Niko ${VERSION}"
InstallDir "$PROGRAMFILES64\Niko"
ShowInstDetails nevershow
ShowUninstDetails nevershow

; the daemon's InstallUpdate asks for the product "Niko" and a version of three numbers over the
; installed window's (experimental/boxdd/update_windows.go)
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "Niko"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "Niko setup"
VIAddVersionKey "LegalCopyright" "Copyright (C) 2026 io.niko"

!uninstfinalize '${SIGN} "%1"' = 0

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_ABORTWARNING
; the installer is an administrator's: the window is started by the user's own Explorer, without those rights
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_FUNCTION StartWindow
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_COMPONENTS
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "Russian"

LangString NeedsSystem ${LANG_ENGLISH} "Niko needs 64-bit (x64) Windows 10 1809 or newer."
LangString NeedsSystem ${LANG_RUSSIAN} "Niko нужна 64-разрядная (x64) Windows 10 1809 или новее."
LangString NewerThere ${LANG_ENGLISH} "A newer Niko is installed ($R1). Its profiles may be unreadable for version ${VERSION}. Install the older version anyway?"
LangString NewerThere ${LANG_RUSSIAN} "Установлена более новая версия Niko ($R1). Версия ${VERSION} может не прочитать её профили. Всё равно поставить старую?"
LangString Closing ${LANG_ENGLISH} "Closing Niko and stopping its service..."
LangString Closing ${LANG_RUSSIAN} "Закрываем Niko и останавливаем службу..."
LangString InUse ${LANG_ENGLISH} "Niko's files are in use and cannot be replaced. Close Niko, or restart the computer, and try again."
LangString InUse ${LANG_RUSSIAN} "Файлы Niko заняты, заменить их нельзя. Закройте Niko или перезагрузите компьютер и попробуйте снова."
LangString NotCopied ${LANG_ENGLISH} "Niko's files could not be written."
LangString NotCopied ${LANG_RUSSIAN} "Не удалось записать файлы Niko."
LangString Installing ${LANG_ENGLISH} "Installing the service..."
LangString Installing ${LANG_RUSSIAN} "Устанавливаем службу..."
LangString NoService ${LANG_ENGLISH} "The Niko service was not installed or did not start:"
LangString NoService ${LANG_RUSSIAN} "Служба Niko не установилась или не запустилась:"
LangString UnProgram ${LANG_ENGLISH} "Niko and its service"
LangString UnProgram ${LANG_RUSSIAN} "Niko и служба"
LangString UnData ${LANG_ENGLISH} "Profiles, settings and node keys of every user"
LangString UnData ${LANG_RUSSIAN} "Профили, настройки и ключи узлов всех пользователей"
LangString UnDataText ${LANG_ENGLISH} "Cannot be undone: a node's access kept only here is lost. Not removed: %LOCALAPPDATA%\Niko of each user."
LangString UnDataText ${LANG_RUSSIAN} "Вернуть нельзя: доступ, который хранится только здесь, пропадёт. Останется %LOCALAPPDATA%\Niko каждого пользователя."

; WHY goes to a window, or with /S nowhere: the exit code is 2
!macro Fail WHY
  SetErrorLevel 2
  MessageBox MB_OK|MB_ICONSTOP "${WHY}" /SD IDOK
  Abort "${WHY}"
!macroend

; Every open window of this installation ends (in the sessions of other users too), its worker with it, and the service
; stops. By the file's path: another program's niko.exe is not this one. The 64-bit PowerShell, the only one that sees a
; 64-bit program's path
!macro StopNiko un
Function ${un}StopNiko
  DetailPrint "$(Closing)"
  ${If} ${FileExists} "$INSTDIR\resources\daemon\niko-daemon.exe"
    nsExec::ExecToLog '"$INSTDIR\resources\daemon\niko-daemon.exe" service stop'
    Pop $0
  ${EndIf}
  nsExec::ExecToLog `"$WINDIR\Sysnative\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "Get-Process -Name niko, niko-daemon -ErrorAction SilentlyContinue | Where-Object { $$_.Path -like '$INSTDIR\*' } | Stop-Process -Force -ErrorAction SilentlyContinue"`
  Pop $0
FunctionEnd
!macroend
!insertmacro StopNiko ""
!insertmacro StopNiko "un."

; $INSTDIR.unfinished: what is in $INSTDIR is no whole installation, from the first file written until the last one, and
; while PutBack takes one away. An installer cut short after the last file leaves a whole Niko, which may well run.
; Beside the directory, as administrators' alone as it: one that lies in it goes with it
!define UNFINISHED "$INSTDIR.unfinished"

; An installation there is set aside whole, tried for ten seconds: a directory with a file open in it cannot be renamed,
; so either all of it moves or nothing is touched. $0: 1 when nothing is in the way. The one set aside by an installer
; that was cut short stays, and what that installer left in its place goes: PutBack has it still
Function SetAside
  ${If} ${FileExists} "$INSTDIR\*.*"
  ${AndIfNot} ${FileExists} "${UNFINISHED}"
    RMDir /r "$INSTDIR.old"
  ${EndIf}
  StrCpy $0 1
  StrCpy $1 0
  ${While} ${FileExists} "$INSTDIR\*.*"
    ClearErrors
    ${If} ${FileExists} "${UNFINISHED}"
      RMDir /r "$INSTDIR"
    ${Else}
      Rename "$INSTDIR" "$INSTDIR.old"
    ${EndIf}
    ${IfNot} ${Errors}
      Return
    ${EndIf}
    ${If} $1 >= 20
      StrCpy $0 0
      Return
    ${EndIf}
    Sleep 500
    IntOp $1 $1 + 1
  ${EndWhile}
FunctionEnd

Function MarkUnfinished
  FileOpen $0 "${UNFINISHED}" w
  FileClose $0
FunctionEnd

Function StartAgain
  ${If} ${FileExists} "$INSTDIR\resources\daemon\niko-daemon.exe"
    nsExec::ExecToLog '"$INSTDIR\resources\daemon\niko-daemon.exe" service start'
    Pop $0
  ${EndIf}
FunctionEnd

; An update that fails, SYSTEM's with nobody to see it above all, leaves no computer without Niko: the version before in
; its place, in the list of programs, and its service installed anew by it (the failed one may have changed it) and
; running. Does nothing where no version was set aside. The programs alone, not the profiles: the first version that
; raises the store's schema has to see to them (niko's libcore/nikostore/schema.go says what is missing)
Function PutBack
  ${IfNot} ${FileExists} "$INSTDIR.old\*.*"
    Return
  ${EndIf}
  Call MarkUnfinished
  SetOutPath "$TEMP"
  Call StopNiko
  StrCpy $1 0
  ${Do}
    RMDir /r "$INSTDIR"
    ClearErrors
    Rename "$INSTDIR.old" "$INSTDIR"
    ${IfNot} ${Errors}
      Delete "${UNFINISHED}"
      ${If} $VersionBefore != ""
        WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayVersion" "$VersionBefore"
      ${EndIf}
      nsExec::ExecToLog '"$INSTDIR\resources\daemon\niko-daemon.exe" service install'
      Pop $0
      Return
    ${EndIf}
    Sleep 500
    IntOp $1 $1 + 1
  ${LoopUntil} $1 >= 20
FunctionEnd

; Every way a started installation fails comes here (Abort; a file that cannot be unpacked, a full disk, which ends the
; section where it stands with no error to ask for). Without the mark there is nothing to undo: the version before was
; not touched, or is back
Function .onInstFailed
  ${If} ${FileExists} "${UNFINISHED}"
    Call PutBack
  ${EndIf}
FunctionEnd

; The programs go first, tried for ten seconds: a program that still runs cannot be deleted. $0: 1 when they are gone
!macro RemovePrograms un
Function ${un}RemovePrograms
  StrCpy $1 0
  ${Do}
    ClearErrors
    Delete "$INSTDIR\niko.exe"
    Delete "$INSTDIR\resources\daemon\niko-daemon.exe"
    Delete "$INSTDIR\resources\daemon\libcronet.dll"
    ${IfNot} ${Errors}
      StrCpy $0 1
      Return
    ${EndIf}
    Sleep 500
    IntOp $1 $1 + 1
  ${LoopUntil} $1 >= 20
  StrCpy $0 0
FunctionEnd
!macroend
!insertmacro RemovePrograms "un."

Function .onInit
  StrCpy $INSTDIR "$PROGRAMFILES64\Niko"
  SetRegView 64
  SetShellVarContext all
  ; the daemon's InstallUpdate starts the installer as SYSTEM with --updated: with no window, which would be SYSTEM's
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "--updated" $R2
  ${IfNot} ${Errors}
    SetSilent silent
  ${EndIf}
  ${IfNot} ${IsNativeAMD64}
  ${OrIfNot} ${AtLeastWin10}
  ${OrIfNot} ${AtLeastBuild} 17763
    MessageBox MB_OK|MB_ICONSTOP "$(NeedsSystem)" /SD IDOK
    SetErrorLevel 2
    Quit
  ${EndIf}
  ReadRegStr $R1 HKLM "${UNINSTALL_KEY}" "DisplayVersion"
  StrCpy $VersionBefore $R1
  ${If} $R1 != ""
    ${VersionCompare} "$R1" "${VERSION}" $R2
    ${If} $R2 == 1
      MessageBox MB_YESNO|MB_ICONEXCLAMATION|MB_DEFBUTTON2 "$(NewerThere)" /SD IDNO IDYES older
      SetErrorLevel 2
      Quit
      older:
    ${EndIf}
  ${EndIf}
FunctionEnd

Function StartWindow
  Exec '"$WINDIR\explorer.exe" "$INSTDIR\niko.exe"'
FunctionEnd

!define FIREWALL_RULE "Niko: devices in a home network"
!macro RemoveFirewallRule
  nsExec::ExecToLog '"$WINDIR\Sysnative\netsh.exe" advfirewall firewall delete rule name="${FIREWALL_RULE}"'
  Pop $0
!macroend

Section "Niko"
  Call StopNiko
  ; nothing of the version before stays: the directory is administrators' alone, and all of it is Niko's
  Call SetAside
  ${If} $0 != 1
    Call StartAgain
    !insertmacro Fail "$(InUse)"
  ${EndIf}

  Call MarkUnfinished
  ClearErrors
  SetOverwrite on
  SetOutPath "$INSTDIR"
  File /r "${SOURCE}/*"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  ${If} ${Errors}
    Call PutBack
    !insertmacro Fail "$(NotCopied)"
  ${EndIf}
  Delete "${UNFINISHED}"

  ; in the list of programs before the service: an installation that ends here can be removed
  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayName" "Niko"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayIcon" "$INSTDIR\niko.exe"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "Publisher" "Niko"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "URLInfoAbout" "https://github.com/arngory/niko"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKLM "${UNINSTALL_KEY}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKLM "${UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINSTALL_KEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKLM "${UNINSTALL_KEY}" "EstimatedSize" $0
  CreateShortcut "$SMPROGRAMS\Niko.lnk" "$INSTDIR\niko.exe"

  DetailPrint "$(Installing)"
  nsExec::ExecToStack '"$INSTDIR\resources\daemon\niko-daemon.exe" service install'
  Pop $0
  Pop $1
  ${If} $0 != 0
    StrCpy $R3 $1
    Call PutBack
    !insertmacro Fail "$(NoService)$\r$\n$R3"
  ${EndIf}
  ; the user's devices in a trusted home network link to the service directly (the setting lan_direct, off by default),
  ; over IPv6 link-local addresses alone: Windows asks nobody about a service and drops what comes in. Without the rule
  ; the devices still meet through the node, so an installation does not fail for it
  !insertmacro RemoveFirewallRule
  nsExec::ExecToLog '"$WINDIR\Sysnative\netsh.exe" advfirewall firewall add rule name="${FIREWALL_RULE}" dir=in action=allow profile=any remoteip=fe80::/10 program="$INSTDIR\resources\daemon\niko-daemon.exe"'
  Pop $0
  RMDir /r "$INSTDIR.old"
SectionEnd

!macro RemoveScheme NAME
  ReadRegStr $0 HKCU "Software\Classes\${NAME}" "NikoLinks"
  ReadRegStr $1 HKCU "Software\Classes\${NAME}\shell\open\command" ""
  ${If} $0 != ""
  ${AndIf} $1 == '"$INSTDIR\niko.exe" "%1"'
    DeleteRegKey HKCU "Software\Classes\${NAME}"
  ${EndIf}
!macroend

Section "un.$(UnProgram)" UnProgramSection
  SectionIn RO
  Call un.StopNiko
  ${If} ${FileExists} "$INSTDIR\resources\daemon\niko-daemon.exe"
    nsExec::ExecToLog '"$INSTDIR\resources\daemon\niko-daemon.exe" service uninstall'
    Pop $0
  ${EndIf}
  Call un.RemovePrograms
  ${If} $0 != 1
    !insertmacro Fail "$(InUse)"
  ${EndIf}
  !insertmacro RemoveFirewallRule
  RMDir /r "$INSTDIR"
  RMDir /r "$INSTDIR.old"
  Delete "${UNFINISHED}"
  Delete "$SMPROGRAMS\Niko.lnk"
  DeleteRegKey HKLM "${UNINSTALL_KEY}"

  ; what the window wrote for this user, where it is still this installation's: the start with the system, the links
  ; (lib/platform/autostart.dart, link_handler.dart: the mark NikoLinks). Another user's stays, and starts nothing
  ReadRegStr $0 HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Niko"
  ${If} $0 == '"$INSTDIR\niko.exe"'
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Niko"
  ${EndIf}
  !insertmacro RemoveScheme "sn"
  !insertmacro RemoveScheme "rcinv1"
  !insertmacro RemoveScheme "rcinv2"
  !insertmacro RemoveScheme "rcinv3"
SectionEnd

Section /o "un.$(UnData)" UnDataSection
  ; rd deletes a link and never what it points to
  nsExec::ExecToLog '"$WINDIR\Sysnative\cmd.exe" /d /c rd /s /q "$APPDATA\Niko"'
  Pop $0
SectionEnd

!insertmacro MUI_UNFUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${UnDataSection} "$(UnDataText)"
!insertmacro MUI_UNFUNCTION_DESCRIPTION_END

; after the sections: it names one of them
Function un.onInit
  StrCpy $INSTDIR "$PROGRAMFILES64\Niko"
  SetRegView 64
  SetShellVarContext all
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "/PURGE" $R2
  ${IfNot} ${Errors}
    !insertmacro SelectSection ${UnDataSection}
  ${EndIf}
FunctionEnd
