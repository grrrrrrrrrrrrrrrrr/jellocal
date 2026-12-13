; The Windows installer, built by scripts/package.sh with NSIS's makensis (which runs on Linux, where
; CI cross-compiles the app). It installs for the current user only, into
; %LOCALAPPDATA%\Programs\Jellocal: no administrator rights, and the app can then write to its own
; folder, so it keeps updating itself as an unzipped release does (src/updates/install/folder.rs).
;
; makensis -DVERSION=<v> -DVI_VERSION=<a.b.c.d> -DSOURCE=<unpacked release> -DOUTFILE=<setup.exe>
; (makensis works from this folder, so SOURCE and OUTFILE are absolute paths.)
;
; SOURCE holds what the release ZIP does: jellocal.exe, GStreamer, and jellocal-files.txt, the list
; of the files the release put there. Upgrading and uninstalling remove exactly what that list
; names (as updates do), so nothing else in the folder is ever deleted, even if the user chose one
; that holds other things.

!ifndef VERSION | VI_VERSION | SOURCE | OUTFILE
  !error "Define VERSION, VI_VERSION, SOURCE and OUTFILE (see scripts/package.sh)."
!endif

Unicode true
ManifestDPIAware true
SetCompressor /SOLID lzma
RequestExecutionLevel user

!define APP "Jellocal"
!define EXE "jellocal.exe"
!define ICON "jellocal.ico"
!define LICENSE "Jellocal-LICENSE.txt"
!define UNINSTALLER "Uninstall Jellocal.exe"
!define MANIFEST "jellocal-files.txt"
; Read by the app too, to keep DisplayVersion current after it updates itself
; (src/updates/install/registration.rs).
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Jellocal"
!define URL "https://github.com/mattsverse/jellocal"

Name "${APP}"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\Programs\${APP}"
; Upgrades go where the last install went.
InstallDirRegKey HKCU "${UNINSTALL_KEY}" "InstallLocation"
BrandingText "${APP} ${VERSION}"

VIProductVersion "${VI_VERSION}"
VIFileVersion "${VI_VERSION}"
VIAddVersionKey "ProductName" "${APP}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "${APP} installer"
VIAddVersionKey "LegalCopyright" "MIT License"

!include "MUI2.nsh"
!include "FileFunc.nsh"
!include "TextFunc.nsh"
!include "WordFunc.nsh"

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_ABORTWARNING

!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Open ${APP}"
; The finish page's second checkbox, put to use for a desktop shortcut.
!define MUI_FINISHPAGE_SHOWREADME
!define MUI_FINISHPAGE_SHOWREADME_TEXT "Add a shortcut to the desktop"
!define MUI_FINISHPAGE_SHOWREADME_NOTCHECKED
!define MUI_FINISHPAGE_SHOWREADME_FUNCTION DesktopShortcut
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

; Waits for Jellocal to be closed: Windows won't replace or delete a running program. A running
; executable can't be opened for writing, which is how this tells.
!macro WAIT_FOR_EXIT UN
Function ${UN}WaitForExit
  retry:
    IfFileExists "$INSTDIR\${EXE}" 0 done
    ClearErrors
    FileOpen $0 "$INSTDIR\${EXE}" a
    IfErrors 0 close
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "${APP} is open. Close it, then choose Retry." \
      /SD IDCANCEL IDRETRY retry
    SetErrorLevel 2
    Quit
  close:
    FileClose $0
  done:
FunctionEnd
!macroend
!insertmacro WAIT_FOR_EXIT ""
!insertmacro WAIT_FOR_EXIT "un."

; Skips a manifest line unless it names a path inside the folder, as the app also insists, and
; holds no wildcard, which Delete would expand.
!macro SKIP_IF_HAS UN TEXT
  ClearErrors
  ${${UN}WordFind} "$1" "${TEXT}" "E#" $2
  IfErrors 0 next
!macroend

; Removes the files the installed release listed in its manifest, with the copies an update moved
; aside or half-wrote beside each, then the folders that leaves empty, then the manifest. Nothing
; else: no other file in the folder is the release's. Sets $R9 to the first file it couldn't
; remove, keeping the manifest so that a second try can finish, or to "" once all are gone.
!macro REMOVE_LISTED UN
Function ${UN}RemoveListed
  StrCpy $R9 ""
  IfFileExists "$INSTDIR\${MANIFEST}" 0 done
  ClearErrors
  FileOpen $0 "$INSTDIR\${MANIFEST}" r
  IfErrors 0 next
  ; There but unreadable: carrying on would lose track of the release's files.
  StrCpy $R9 "$INSTDIR\${MANIFEST}"
  Return
  next:
    ClearErrors
    FileRead $0 $1
    IfErrors close
    ${${UN}TrimNewLines} "$1" $1
    StrCmp $1 "" next
    !insertmacro SKIP_IF_HAS "${UN}" ".."
    !insertmacro SKIP_IF_HAS "${UN}" ":"
    !insertmacro SKIP_IF_HAS "${UN}" "*"
    !insertmacro SKIP_IF_HAS "${UN}" "?"
    ${${UN}WordReplace} "$1" "/" "\" "+" $1
    Delete "$INSTDIR\$1"
    IfFileExists "$INSTDIR\$1" 0 removed
    StrCpy $R9 "$INSTDIR\$1"
    FileClose $0
    Return
  removed:
    ; The app names them <file>.jellocal-old, then .jellocal-old2 and on (folder.rs).
    Delete "$INSTDIR\$1.jellocal-old*"
    Delete "$INSTDIR\$1.jellocal-new"
    ${${UN}GetParent} "$INSTDIR\$1" $2
  parent:
    StrCmp $2 "$INSTDIR" next
    StrCmp $2 "" next
    RMDir "$2"
    ${${UN}GetParent} "$2" $2
    Goto parent
  close:
    FileClose $0
    Delete "$INSTDIR\${MANIFEST}"
  done:
FunctionEnd

; Stops, leaving everything else as it was, if RemoveListed couldn't remove a file.
Function ${UN}StopIfNotRemoved
  StrCmp $R9 "" 0 +2
  Return
  MessageBox MB_OK|MB_ICONSTOP "Couldn't remove $R9. Close any program using it, then try again." \
    /SD IDOK
  SetErrorLevel 2
  Quit
FunctionEnd
!macroend
!insertmacro REMOVE_LISTED ""
!insertmacro REMOVE_LISTED "un."

Function DesktopShortcut
  CreateShortcut "$DESKTOP\${APP}.lnk" "$INSTDIR\${EXE}" "" "$INSTDIR\${ICON}"
FunctionEnd

Section "Install"
  SetShellVarContext current
  Call WaitForExit
  ; The release being replaced may ship files this one doesn't, such as a GStreamer plugin it
  ; dropped; left behind, they'd be loaded.
  Call RemoveListed
  Call StopIfNotRemoved

  SetOutPath "$INSTDIR"
  ; Not the release's README and LICENSE: the manifest leaves them out, so nothing would remove
  ; them, and the folder chosen may have its own. The license notice goes under a name of the
  ; installer's own instead, as the icon does.
  File /r /x README.md /x LICENSE "${SOURCE}/*.*"
  File "/oname=${LICENSE}" "${SOURCE}/LICENSE"
  File "${ICON}"
  WriteUninstaller "$INSTDIR\${UNINSTALLER}"

  CreateShortcut "$SMPROGRAMS\${APP}.lnk" "$INSTDIR\${EXE}" "" "$INSTDIR\${ICON}"

  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName" "${APP}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "Publisher" "${APP}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayIcon" "$INSTDIR\${ICON}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\${UNINSTALLER}"'
  WriteRegStr HKCU "${UNINSTALL_KEY}" "QuietUninstallString" '"$INSTDIR\${UNINSTALLER}" /S'
  WriteRegStr HKCU "${UNINSTALL_KEY}" "URLInfoAbout" "${URL}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "HelpLink" "${URL}/issues"
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoRepair" 1
  ; In KiB, as Windows expects.
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "EstimatedSize" "$0"
SectionEnd

; Downloads, settings and sign-ins (%APPDATA%\jellocal, the credential store) are the user's, and
; stay.
Section "Uninstall"
  SetShellVarContext current
  Call un.WaitForExit
  Call un.RemoveListed
  Call un.StopIfNotRemoved
  Delete "$INSTDIR\${ICON}"
  Delete "$INSTDIR\${LICENSE}"
  Delete "$INSTDIR\${UNINSTALLER}"
  RMDir "$INSTDIR"

  ; The shortcuts and the entry in installed apps are only this copy's if it's the one registered:
  ; installed again in another folder, the other copy has them now.
  ReadRegStr $0 HKCU "${UNINSTALL_KEY}" "InstallLocation"
  StrCmp $0 "$INSTDIR" 0 done
  Delete "$SMPROGRAMS\${APP}.lnk"
  Delete "$DESKTOP\${APP}.lnk"
  DeleteRegKey HKCU "${UNINSTALL_KEY}"
  done:
SectionEnd
