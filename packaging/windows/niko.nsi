; Niko's installer for Windows (x64): the window, the service niko-daemon and naive's library into Program Files, the
; service installed by the daemon itself (`niko-daemon.exe service install`: LocalSystem, the installation's and the
; state's access control, the start with the system), the menu entry, the uninstaller.
;
; Built by build_installer.sh, which gives VERSION (1.2.3), SOURCE (the tree to install), TOOL (the daemon whose commands
; it uses itself), OUTPUT and SIGN (the command that signs the uninstaller). NSIS 3.11 or newer: before it, an installer run as SYSTEM, as the daemon's InstallUpdate
; runs this one, took plug-ins from a directory another user could write in (CVE-2025-43715).
;
;   Niko-setup.exe /S [/NOSERVICE] [/D=C:\folder\Niko]
;                              silent: exit code 0, or 2 where it did not install. /D= is the last and has no quotes
;   uninstall.exe /S [/PURGE]  silent; /PURGE: every user's profiles, settings and keys as well
;
; The place is Program Files\Niko or one the user chose for the first installation; an update stays where Niko is. The
; service runs from it as the system, so a folder is taken only where no ordinary user can change it or one above it:
; the daemon says so (`service prepare-folder`), and makes it with an access of its own.
;
; All the installer keeps for itself while it works lies inside that folder: what is beside it, other users may be able
; to write.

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
; 1: Niko is installed, in $INSTDIR
Var Installed
; the daemon this installer brings, for its commands about an installation
Var Tool
; 1: the service was installed when the installer began
Var HadService
; 1: started by the daemon's InstallUpdate, with --force-run where a window asked for it
Var ByService
; 1: the folder is known to be administrators' alone. Until then nothing in it is touched, whatever marks it has
Var Ours
; 1: the folder was there when the installer began
Var FolderWas
; where Niko is, when that folder fits no more and another was taken
Var LeftFolder

Name "Niko"
OutFile "${OUTPUT}"
BrandingText "Niko ${VERSION}"
InstallDir "$PROGRAMFILES64\Niko"
; D:\ is taken for D:\Niko
AllowRootDirInstall true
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
!define MUI_WELCOMEFINISHPAGE_BITMAP "${PICTURES}/side.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "${PICTURES}/side.bmp"
!define MUI_COMPONENTSPAGE_SMALLDESC
!define MUI_WELCOMEPAGE_TEXT "$(Welcome)"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_COMPONENTS
!define MUI_PAGE_CUSTOMFUNCTION_PRE FolderPageShown
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE FolderPageLeft
!insertmacro MUI_PAGE_DIRECTORY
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
LangString Welcome ${LANG_ENGLISH} "This installs Niko ${VERSION}.$\r$\n$\r$\nAn open Niko closes by itself. The profiles, settings and node keys of an installed version stay, and the connection comes back after the update."
LangString Welcome ${LANG_RUSSIAN} "Будет установлена Niko ${VERSION}.$\r$\n$\r$\nОткрытая Niko закроется сама. Профили, настройки и ключи узлов установленной версии останутся, соединение после обновления вернётся."
LangString Checking ${LANG_ENGLISH} "Checking the folder..."
LangString Checking ${LANG_RUSSIAN} "Проверяем папку..."
LangString Closing ${LANG_ENGLISH} "Closing Niko and stopping its service..."
LangString Closing ${LANG_RUSSIAN} "Закрываем Niko и останавливаем службу..."
LangString InUse ${LANG_ENGLISH} "Niko's files are in use and cannot be replaced."
LangString InUse ${LANG_RUSSIAN} "Файлы Niko заняты, заменить их нельзя."
LangString HeldBy ${LANG_ENGLISH} "They are held by: $R4."
LangString HeldBy ${LANG_RUSSIAN} "Их держит: $R4."
LangString CloseThem ${LANG_ENGLISH} "Close it and press Retry. Cancel leaves the installed version as it was."
LangString CloseThem ${LANG_RUSSIAN} "Закройте эту программу и нажмите «Повтор». «Отмена» оставит установленную версию как была."
LangString Replaceable ${LANG_ENGLISH} "This folder does not fit: it, or a folder above it, can be changed without an administrator's rights, and the Niko service runs from it with the system's. Choose a folder in Program Files, or directly in the root of a drive."
LangString Replaceable ${LANG_RUSSIAN} "Эта папка не подходит: её или папку над ней можно изменить без прав администратора, а служба Niko работает из неё с правами системы. Выберите папку в Program Files или прямо в корне диска."
LangString NotLocal ${LANG_ENGLISH} "This folder does not fit: a fixed drive of this computer with NTFS is needed, not a network or removable one."
LangString NotLocal ${LANG_RUSSIAN} "Эта папка не подходит: нужен постоянный диск этого компьютера с NTFS, не сетевой и не съёмный."
LangString NotEmpty ${LANG_ENGLISH} "There are other files in $INSTDIR already. Niko needs a folder of its own."
LangString NotEmpty ${LANG_RUSSIAN} "В папке $INSTDIR уже есть другие файлы. Niko нужна своя папка."
LangString NoFolder ${LANG_ENGLISH} "The folder $INSTDIR could not be made:"
LangString NoFolder ${LANG_RUSSIAN} "Не удалось создать папку $INSTDIR:"
LangString NotCopied ${LANG_ENGLISH} "Niko's files could not be written."
LangString NotCopied ${LANG_RUSSIAN} "Не удалось записать файлы Niko."
LangString Installing ${LANG_ENGLISH} "Installing the service..."
LangString Installing ${LANG_RUSSIAN} "Устанавливаем службу..."
LangString NoService ${LANG_ENGLISH} "The Niko service was not installed or did not start:"
LangString NoService ${LANG_RUSSIAN} "Служба Niko не установилась или не запустилась:"
LangString WithoutService ${LANG_ENGLISH} "Niko is installed and works without the service: as a proxy for programs, with no VPN for the whole computer."
LangString WithoutService ${LANG_RUSSIAN} "Niko установлена и работает без службы: как прокси для программ, без VPN на весь компьютер."
LangString Program ${LANG_ENGLISH} "Niko"
LangString Program ${LANG_RUSSIAN} "Niko"
LangString ProgramText ${LANG_ENGLISH} "The program itself."
LangString ProgramText ${LANG_RUSSIAN} "Сама программа."
LangString Service ${LANG_ENGLISH} "The service: VPN for the whole computer"
LangString Service ${LANG_RUSSIAN} "Служба: VPN на весь компьютер"
LangString ServiceText ${LANG_ENGLISH} "Without it Niko works as a proxy only. It can be added later by this installer."
LangString ServiceText ${LANG_RUSSIAN} "Без неё Niko работает только как прокси. Добавить её можно позже этим же установщиком."
LangString Desktop ${LANG_ENGLISH} "A shortcut on the desktop"
LangString Desktop ${LANG_RUSSIAN} "Ярлык на рабочем столе"
LangString DesktopText ${LANG_ENGLISH} "For every user of the computer."
LangString DesktopText ${LANG_RUSSIAN} "Для всех пользователей компьютера."
LangString UnProgram ${LANG_ENGLISH} "Niko and its service"
LangString UnProgram ${LANG_RUSSIAN} "Niko и служба"
LangString UnData ${LANG_ENGLISH} "Profiles, settings and node keys of every user"
LangString UnData ${LANG_RUSSIAN} "Профили, настройки и ключи узлов всех пользователей"
LangString UnDataText ${LANG_ENGLISH} "Cannot be undone: a node's access kept only here is lost. Not removed: %LOCALAPPDATA%\Niko of each user."
LangString UnDataText ${LANG_RUSSIAN} "Вернуть нельзя: доступ, который хранится только здесь, пропадёт. Останется %LOCALAPPDATA%\Niko каждого пользователя."

!macro KeepWhy WHY
  ${If} $VersionBefore != ""
    WriteRegStr HKLM "${UNINSTALL_KEY}" "LastError" "${WHY}"
  ${EndIf}
!macroend

; WHY goes to a window; with /S the exit code is 2, and Niko's next window reads it from the list of programs
!macro Fail WHY
  SetErrorLevel 2
  !insertmacro KeepWhy "${WHY}"
  MessageBox MB_OK|MB_ICONSTOP "${WHY}" /SD IDOK
  Abort "${WHY}"
!macroend

; The service stops and stays so until `service install`; every open window of this installation ends (in the sessions
; of other users too), its worker with it. By the file's path: another program's niko.exe is not this one
Function StopNiko
  DetailPrint "$(Closing)"
  nsExec::ExecToLog '"$Tool" service release "$INSTDIR"'
  Pop $0
FunctionEnd

; the uninstaller brings no daemon of its own: the installed one ends every program but itself
Function un.StopNiko
  DetailPrint "$(Closing)"
  ${If} ${FileExists} "$INSTDIR\resources\daemon\niko-daemon.exe"
    nsExec::ExecToLog '"$INSTDIR\resources\daemon\niko-daemon.exe" service release "$INSTDIR"'
    Pop $0
  ${EndIf}
FunctionEnd

; Inside $INSTDIR, as administrators' alone as it, .previous: the version before, until the new one's service runs. Two
; marks say where a whole version is, for this installer and for the next one where this was cut short:
;   none          in the folder; .previous is what an installer cut short after its last file left, and may go
;   .moving       partly in the folder, partly in .previous, nothing in both, on its way there or back
;   .unfinished   in .previous (none at a first installation); what is in the folder is a piece of another, and may go.
;                 With .moving beside it too: the move is whole
; Nothing is deleted that the marks do not say may go
!define UNFINISHED "$INSTDIR\.unfinished"
!define MOVING "$INSTDIR\.moving"
!define PREVIOUS "$INSTDIR\.previous"

; Everything in FROM but the installer's own goes to TO; $0: 1 when all of it did. What did stays there: the next try
; is for the rest. The folder itself stays: a program that only stands in it (a console, a browser started from Niko)
; keeps Windows from renaming it
!macro MoveAll NAME FROM TO
Function ${NAME}
  StrCpy $0 1
  FindFirst $R5 $R6 "${FROM}\*.*"
  ${DoWhile} $R6 != ""
    ${If} $R6 != "."
    ${AndIf} $R6 != ".."
    ${AndIf} $R6 != ".previous"
    ${AndIf} $R6 != ".unfinished"
    ${AndIf} $R6 != ".moving"
      ClearErrors
      Rename "${FROM}\$R6" "${TO}\$R6"
      ${If} ${Errors}
        StrCpy $0 0
      ${EndIf}
    ${EndIf}
    FindNext $R5 $R6
  ${Loop}
  FindClose $R5
FunctionEnd
!macroend
!insertmacro MoveAll MoveAside "$INSTDIR" "${PREVIOUS}"
!insertmacro MoveAll MoveBack "${PREVIOUS}" "$INSTDIR"

; Everything in $INSTDIR is deleted, but the installer's own where it is the installer that asks; $0: 1 when it is gone
!macro ClearFolder un
Function ${un}ClearFolder
  StrCpy $0 1
  FindFirst $R5 $R6 "$INSTDIR\*.*"
  ${DoWhile} $R6 != ""
    ${If} $R6 != "."
    ${AndIf} $R6 != ".."
!if "${un}" == ""
    ${AndIf} $R6 != ".previous"
    ${AndIf} $R6 != ".unfinished"
    ${AndIf} $R6 != ".moving"
!endif
      ${If} ${FileExists} "$INSTDIR\$R6\*.*"
        RMDir /r "$INSTDIR\$R6"
      ${Else}
        Delete "$INSTDIR\$R6"
      ${EndIf}
      ${If} ${FileExists} "$INSTDIR\$R6"
        StrCpy $0 0
      ${EndIf}
    ${EndIf}
    FindNext $R5 $R6
  ${Loop}
  FindClose $R5
FunctionEnd
!macroend
!insertmacro ClearFolder ""
!insertmacro ClearFolder "un."

!macro Mark FILE
  FileOpen $0 "${FILE}" w
  FileClose $0
!macroend

; A mark that stays says what is not so, and the next run would believe it: a scanner that holds one is waited for, ten
; seconds. The file is on the stack; $0: 1 when it is gone
Function Unmark
  Exch $R9
  StrCpy $R8 0
  ${Do}
    StrCpy $0 1
    Delete "$R9"
    ${IfNot} ${FileExists} "$R9"
      ${ExitDo}
    ${EndIf}
    StrCpy $0 0
    Sleep 500
    IntOp $R8 $R8 + 1
  ${LoopUntil} $R8 >= 20
  Pop $R9
FunctionEnd
!macro Unmark FILE
  Push "${FILE}"
  Call Unmark
!macroend

; What .moving says is on its way comes back, tried for ten seconds; $0: 1 when all is in its place
Function TakeBack
  StrCpy $0 1
  ${IfNot} ${FileExists} "${MOVING}"
    Return
  ${EndIf}
  StrCpy $R7 0
  ${Do}
    Call MoveBack
    ${If} $0 == 1
      RMDir "${PREVIOUS}"
      ; one that stays: all in the folder, nothing in .previous, which the next move aside begins from
      !insertmacro Unmark "${MOVING}"
      StrCpy $0 1
      Return
    ${EndIf}
    Sleep 500
    IntOp $R7 $R7 + 1
  ${LoopUntil} $R7 >= 20
FunctionEnd

; The version there is set aside, tried for ten seconds: all of it or nothing. $0: 1 when nothing is in the way. The one
; set aside by an installer that was cut short stays, and what that installer left in its place goes: PutBack has it still
Function SetAside
  StrCpy $R7 0
  ${Do}
    StrCpy $0 1
    ${If} ${FileExists} "${UNFINISHED}"
      Call ClearFolder
    ${Else}
      ${IfNot} ${FileExists} "${MOVING}"
        RMDir /r "${PREVIOUS}"
        ${If} ${FileExists} "${PREVIOUS}\*.*"
          StrCpy $0 0
        ${Else}
          CreateDirectory "${PREVIOUS}"
          !insertmacro Mark "${MOVING}"
          StrCpy $0 1
          ${IfNot} ${FileExists} "${MOVING}"
            StrCpy $0 0
          ${EndIf}
        ${EndIf}
      ${EndIf}
      ${If} $0 == 1
        ; gone already where a move back was cut short after its last file
        CreateDirectory "${PREVIOUS}"
        Call MoveAside
      ${EndIf}
    ${EndIf}
    ${If} $0 == 1
      Return
    ${EndIf}
    Sleep 500
    IntOp $R7 $R7 + 1
  ${LoopUntil} $R7 >= 20
  ${IfNot} ${FileExists} "${UNFINISHED}"
    Call TakeBack
  ${EndIf}
  StrCpy $0 0
FunctionEnd

; Up to 0.2.1 the installer set the version before aside as $INSTDIR.old, in Program Files alone: one that was cut short
; is put back first, tried for ten seconds, and goes only where the folder has a whole version. $0: 1 when it is done
Function OldLeftovers
  StrCpy $0 1
  ${If} $INSTDIR != "$PROGRAMFILES64\Niko"
    Return
  ${EndIf}
  ${If} ${FileExists} "$INSTDIR.old\*.*"
  ${AndIfNot} ${FileExists} "${PREVIOUS}\*.*"
    ${If} ${FileExists} "$INSTDIR.unfinished"
    ${OrIfNot} ${FileExists} "$INSTDIR\niko.exe"
      StrCpy $R7 0
      ${Do}
        RMDir /r "$INSTDIR"
        ClearErrors
        Rename "$INSTDIR.old" "$INSTDIR"
        ${IfNot} ${Errors}
          Delete "$INSTDIR.unfinished"
          Return
        ${EndIf}
        Sleep 500
        IntOp $R7 $R7 + 1
      ${LoopUntil} $R7 >= 20
      StrCpy $0 0
      Return
    ${EndIf}
  ${EndIf}
  RMDir /r "$INSTDIR.old"
  Delete "$INSTDIR.unfinished"
FunctionEnd

; the version in the folder that was refused: its service was stopped all the same. One that will not have the folder any
; more only starts the service as it is
Function StartLeft
  nsExec::ExecToLog '"$LeftFolder\resources\daemon\niko-daemon.exe" service install'
  Pop $0
  ${If} $0 != 0
    nsExec::ExecToLog '"$WINDIR\Sysnative\sc.exe" start niko-daemon'
    Pop $0
  ${EndIf}
FunctionEnd

; the version there runs on, as its own service: `service install` sets what StopNiko took from it
Function StartAgain
  ${If} ${FileExists} "$INSTDIR\resources\daemon\niko-daemon.exe"
  ${AndIf} $HadService == 1
    nsExec::ExecToLog '"$INSTDIR\resources\daemon\niko-daemon.exe" service install'
    Pop $0
  ${ElseIf} $LeftFolder != ""
  ${AndIf} $HadService == 1
    Call StartLeft
  ${EndIf}
FunctionEnd

; An update that fails, SYSTEM's with nobody to see it above all, leaves no computer without Niko: the version before in
; its place, in the list of programs, and its service installed anew by it (the failed one may have changed it) and
; running. A first installation leaves nothing. The programs alone, not the profiles: the first version that raises the
; store's schema has to see to them (niko's libcore/nikostore/schema.go says what is missing)
Function PutBack
  SetOutPath "$TEMP"
  Call StopNiko
  ${IfNot} ${FileExists} "${MOVING}"
  ${OrIf} ${FileExists} "${UNFINISHED}"
    !insertmacro Mark "${UNFINISHED}"
    StrCpy $R7 0
    ${Do}
      Call ClearFolder
      ${If} $0 == 1
        ${ExitDo}
      ${EndIf}
      Sleep 500
      IntOp $R7 $R7 + 1
    ${LoopUntil} $R7 >= 20
    ${If} $0 != 1
      Return
    ${EndIf}
    !insertmacro Mark "${MOVING}"
    ${IfNot} ${FileExists} "${MOVING}"
      Return
    ${EndIf}
    ; nothing comes back into a folder that the mark says may be emptied
    !insertmacro Unmark "${UNFINISHED}"
    ${If} $0 != 1
      Return
    ${EndIf}
  ${EndIf}
  Call TakeBack
  ${If} $0 != 1
    Return
  ${EndIf}
  StrCpy $Ours 0
  ${If} $VersionBefore != ""
    WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayVersion" "$VersionBefore"
  ${EndIf}
  Call StartAgain
  ; empty: there was no version before
  ${If} $FolderWas != 1
    RMDir "$INSTDIR"
  ${EndIf}
FunctionEnd

; Every way a started installation fails comes here (Abort; a file that cannot be unpacked, a full disk, which ends the
; section where it stands with no error to ask for). Without a mark there is nothing to undo: the version before was
; not touched, or is back. In a folder that was refused the marks are somebody else's
Function .onInstFailed
  ${If} $Ours == 1
    ${If} ${FileExists} "${UNFINISHED}"
    ${OrIf} ${FileExists} "${MOVING}"
      Call PutBack
    ${EndIf}
  ${EndIf}
  Call OpenAgain
FunctionEnd

; the window that asked the service for the update was closed: it opens again, whatever came of the update
Function OpenAgain
  ${If} $ByService == 1
    nsExec::ExecToLog '"$Tool" service open-window "$INSTDIR"'
    Pop $0
  ${EndIf}
FunctionEnd

Function .onInstSuccess
  Call OpenAgain
FunctionEnd

; The folder in $INSTDIR, made (FLAG empty) or only tried (--check). $0: 0, or the daemon's code; $R3: its words
!macro PrepareFolder FLAG
  nsExec::ExecToStack '"$Tool" service prepare-folder ${FLAG} "$INSTDIR"'
  Pop $0
  Pop $R3
  ${Select} $0
  ${Case} 0
  ${Case} 11
    StrCpy $R3 "$(Replaceable)"
  ${Case} 12
    StrCpy $R3 "$(NotLocal)"
  ${Case} 13
    StrCpy $R3 "$(NotEmpty)"
    ; a piece that an installer up to 0.2.1 left, cut short at its first files: its marks lie beside the folder, where
    ; administrators alone write. The mark within says the same to the daemon and to SetAside
    ${If} $INSTDIR == "$PROGRAMFILES64\Niko"
      ${If} ${FileExists} "$INSTDIR.unfinished"
      ${OrIf} ${FileExists} "$INSTDIR.old\niko.exe"
        StrCpy $0 0
        !if "${FLAG}" == ""
          !insertmacro Mark "${UNFINISHED}"
          nsExec::ExecToStack '"$Tool" service prepare-folder "$INSTDIR"'
          Pop $0
          Pop $R3
        !endif
      ${EndIf}
    ${EndIf}
  ${CaseElse}
    StrCpy $R3 "$(NoFolder)$\r$\n$R3"
  ${EndSelect}
!macroend

Function UnpackTool
  ${If} $Tool == ""
    InitPluginsDir
    SetOutPath "$PLUGINSDIR"
    File "/oname=niko-daemon.exe" "${TOOL}"
    StrCpy $Tool "$PLUGINSDIR\niko-daemon.exe"
    SetOutPath "$TEMP"
  ${EndIf}
FunctionEnd

; An update stays where Niko is, unless that folder fits no more: then it is a first installation, elsewhere
Function FolderPageShown
  ${If} $Installed != 1
    Return
  ${EndIf}
  Banner::show /set 76 "$(Checking)" "Niko ${VERSION}"
  Call UnpackTool
  !insertmacro PrepareFolder "--check"
  Banner::destroy
  ${If} $0 == 0
    Abort
  ${EndIf}
  MessageBox MB_OK|MB_ICONEXCLAMATION "$INSTDIR$\r$\n$\r$\n$R3"
  StrCpy $Installed 0
  StrCpy $VersionBefore ""
  StrCpy $LeftFolder "$INSTDIR"
  StrCpy $INSTDIR "$PROGRAMFILES64\Niko"
FunctionEnd

; Niko's folder is its own: all in it is Niko's, and goes with it
Function OwnFolder
  ${GetFileName} "$INSTDIR" $0
  ${If} $0 != "Niko"
    StrCpy $0 "$INSTDIR" 1 -1
    ${If} $0 == "\"
      StrCpy $INSTDIR "$INSTDIR" -1
    ${EndIf}
    StrCpy $INSTDIR "$INSTDIR\Niko"
  ${EndIf}
FunctionEnd

Function FolderPageLeft
  Call OwnFolder
  Banner::show /set 76 "$(Checking)" "Niko ${VERSION}"
  Call UnpackTool
  !insertmacro PrepareFolder "--check"
  Banner::destroy
  ${If} $0 != 0
    MessageBox MB_OK|MB_ICONEXCLAMATION "$R3"
    Abort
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

Function StartWindow
  Exec '"$WINDIR\explorer.exe" "$INSTDIR\niko.exe"'
FunctionEnd

!define FIREWALL_RULE "Niko: devices in a home network"
!macro RemoveFirewallRule
  nsExec::ExecToLog '"$WINDIR\Sysnative\netsh.exe" advfirewall firewall delete rule name="${FIREWALL_RULE}"'
  Pop $0
!macroend

Section "$(Program)" ProgramSection
  SectionIn RO
  ${If} $Installed != 1
    Call OwnFolder
  ${EndIf}
  Call UnpackTool
  ${If} ${FileExists} "$INSTDIR\*.*"
    StrCpy $FolderWas 1
  ${EndIf}
  ; before anything stops: a folder that does not fit is no reason to
  !insertmacro PrepareFolder ""
  ${If} $0 != 0
    !insertmacro Fail "$R3"
  ${EndIf}
  StrCpy $Ours 1
  Call StopNiko
  Call OldLeftovers
  ${If} $0 != 1
    Call StartAgain
    !insertmacro Fail "$(InUse)"
  ${EndIf}
  ; nothing of the version before stays: the folder is administrators' alone, and all of it is Niko's
  ${Do}
    Call SetAside
    ${If} $0 == 1
      ${ExitDo}
    ${EndIf}
    ; who it is, in UTF-16: the plug-in reads a program's output in the system's code page
    nsExec::ExecToLog '"$Tool" service holders "$INSTDIR" "$PLUGINSDIR\holders.txt"'
    Pop $0
    StrCpy $R4 ""
    ClearErrors
    FileOpen $1 "$PLUGINSDIR\holders.txt" r
    ${IfNot} ${Errors}
      FileReadUTF16LE $1 $R4
      FileClose $1
    ${EndIf}
    StrCpy $R3 "$(InUse)"
    ${If} $R4 != ""
      StrCpy $R3 "$R3 $(HeldBy)"
    ${EndIf}
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "$R3$\r$\n$\r$\n$(CloseThem)" /SD IDCANCEL IDRETRY again
    ; with a mark there: .onInstFailed tries once more
    ${IfNot} ${FileExists} "${UNFINISHED}"
    ${AndIfNot} ${FileExists} "${MOVING}"
      Call StartAgain
    ${EndIf}
    SetErrorLevel 2
    !insertmacro KeepWhy "$R3"
    Abort "$R3"
    again:
  ${Loop}

  !insertmacro Mark "${UNFINISHED}"
  ${IfNot} ${FileExists} "${UNFINISHED}"
    Call PutBack
    !insertmacro Fail "$(NotCopied)"
  ${EndIf}
  !insertmacro Unmark "${MOVING}"
  ${If} $0 != 1
    Call PutBack
    !insertmacro Fail "$(NotCopied)"
  ${EndIf}
  ClearErrors
  SetOverwrite on
  SetOutPath "$INSTDIR"
  File /r "${SOURCE}/*"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  ${If} ${Errors}
    Call PutBack
    !insertmacro Fail "$(NotCopied)"
  ${EndIf}
  !insertmacro Unmark "${UNFINISHED}"
  ${If} $0 != 1
    Call PutBack
    !insertmacro Fail "$(NotCopied)"
  ${EndIf}

  ; in the list of programs before the service: an installation that ends here can be removed
  DeleteRegValue HKLM "${UNINSTALL_KEY}" "LastError"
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

SectionEnd

Section "$(Service)" ServiceSection
  DetailPrint "$(Installing)"
  nsExec::ExecToStack '"$INSTDIR\resources\daemon\niko-daemon.exe" service install'
  Pop $0
  Pop $R3
  ${If} $0 != 0
    ${If} ${FileExists} "${PREVIOUS}\niko.exe"
      Call PutBack
      !insertmacro Fail "$(NoService)$\r$\n$R3"
    ${EndIf}
    ; a first installation: what works without the service stays
    SetErrorLevel 2
    MessageBox MB_OK|MB_ICONEXCLAMATION "$(NoService)$\r$\n$R3$\r$\n$\r$\n$(WithoutService)" /SD IDOK
    ${If} $LeftFolder != ""
    ${AndIf} $HadService == 1
      ; the service is still the one of the version in the folder left behind
      Call StartLeft
    ${Else}
      nsExec::ExecToLog '"$INSTDIR\resources\daemon\niko-daemon.exe" service uninstall'
      Pop $0
    ${EndIf}
  ${Else}
    ; the user's devices in a trusted home network link to the service directly (the setting lan_direct, off by
    ; default), over IPv6 link-local addresses alone: Windows asks nobody about a service and drops what comes in.
    ; Without the rule the devices still meet through the node, so an installation does not fail for it
    !insertmacro RemoveFirewallRule
    nsExec::ExecToLog '"$WINDIR\Sysnative\netsh.exe" advfirewall firewall add rule name="${FIREWALL_RULE}" dir=in action=allow profile=any remoteip=fe80::/10 program="$INSTDIR\resources\daemon\niko-daemon.exe"'
    Pop $0
  ${EndIf}
SectionEnd

Section /o "$(Desktop)" DesktopSection
  CreateShortcut "$DESKTOP\Niko.lnk" "$INSTDIR\niko.exe"
SectionEnd

; what was not chosen goes, and so does the version before
Section "-"
  ${IfNot} ${SectionIsSelected} ${ServiceSection}
  ${AndIf} $HadService == 1
    nsExec::ExecToLog '"$INSTDIR\resources\daemon\niko-daemon.exe" service uninstall'
    Pop $0
    !insertmacro RemoveFirewallRule
  ${EndIf}
  ${IfNot} ${SectionIsSelected} ${DesktopSection}
    Delete "$DESKTOP\Niko.lnk"
  ${EndIf}
  RMDir /r "${PREVIOUS}"
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${ProgramSection} "$(ProgramText)"
  !insertmacro MUI_DESCRIPTION_TEXT ${ServiceSection} "$(ServiceText)"
  !insertmacro MUI_DESCRIPTION_TEXT ${DesktopSection} "$(DesktopText)"
!insertmacro MUI_FUNCTION_DESCRIPTION_END

; after the sections: it names two of them
Function .onInit
  SetRegView 64
  SetShellVarContext all
  ; the daemon's InstallUpdate starts the installer as SYSTEM with --updated: with no window, which would be SYSTEM's
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "--updated" $R2
  ${IfNot} ${Errors}
    SetSilent silent
    ClearErrors
    ${GetOptions} $R0 "--force-run" $R2
    ${IfNot} ${Errors}
      StrCpy $ByService 1
    ${EndIf}
  ${EndIf}
  ${IfNot} ${IsNativeAMD64}
  ${OrIfNot} ${AtLeastWin10}
  ${OrIfNot} ${AtLeastBuild} 17763
    MessageBox MB_OK|MB_ICONSTOP "$(NeedsSystem)" /SD IDOK
    SetErrorLevel 2
    Quit
  ${EndIf}
  ReadRegStr $R1 HKLM "${UNINSTALL_KEY}" "DisplayVersion"
  ; administrators alone write there: Niko is updated where it is. Where it is no more (its drive was taken away, its
  ; folder deleted), this is a first installation
  ReadRegStr $R2 HKLM "${UNINSTALL_KEY}" "InstallLocation"
  ${If} $R1 != ""
  ${AndIf} $R2 != ""
    ${If} ${FileExists} "$R2\niko.exe"
    ${OrIf} ${FileExists} "$R2\.previous\*.*"
    ${OrIf} ${FileExists} "$R2.old\niko.exe"
      StrCpy $Installed 1
      StrCpy $INSTDIR "$R2"
    ${EndIf}
  ${EndIf}
  ${If} $Installed == 1
    StrCpy $VersionBefore $R1
  ${Else}
    StrCpy $R1 ""
  ${EndIf}
  ReadRegStr $R2 HKLM "SYSTEM\CurrentControlSet\Services\niko-daemon" "ImagePath"
  ${If} $R2 != ""
    StrCpy $HadService 1
  ${EndIf}
  ; what was chosen for the version there
  ${If} $Installed == 1
  ${AndIf} $HadService != 1
    !insertmacro UnselectSection ${ServiceSection}
  ${EndIf}
  ${If} ${FileExists} "$DESKTOP\Niko.lnk"
    !insertmacro SelectSection ${DesktopSection}
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/NOSERVICE" $R2
  ${IfNot} ${Errors}
    !insertmacro UnselectSection ${ServiceSection}
  ${EndIf}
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
  Call un.ClearFolder
  ; Another user's start with the system and links name niko.exe here still. In Program Files nobody but an administrator
  ; can put another in its place; anywhere else the folder stays, empty and administrators' alone, to keep it so
  StrLen $1 "$PROGRAMFILES64\"
  StrCpy $0 "$INSTDIR" $1
  ${If} $0 == "$PROGRAMFILES64\"
    RMDir "$INSTDIR"
  ${EndIf}
  Delete "$SMPROGRAMS\Niko.lnk"
  Delete "$DESKTOP\Niko.lnk"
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
  SetRegView 64
  SetShellVarContext all
  ; where the installer put Niko, whatever folder this was started with
  ReadRegStr $0 HKLM "${UNINSTALL_KEY}" "InstallLocation"
  ${If} $0 != ""
    StrCpy $INSTDIR "$0"
  ${EndIf}
  ${IfNot} ${FileExists} "$INSTDIR\uninstall.exe"
    SetErrorLevel 2
    Quit
  ${EndIf}
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "/PURGE" $R2
  ${IfNot} ${Errors}
    !insertmacro SelectSection ${UnDataSection}
  ${EndIf}
FunctionEnd
