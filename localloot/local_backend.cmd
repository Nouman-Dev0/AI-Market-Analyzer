@echo off
rem Runs the Firebase backend on this computer. See functions/README.md.
setlocal
cd /d "%~dp0"
set "PATH=%ProgramFiles%\nodejs;%APPDATA%\npm;%PATH%"
where java >nul 2>nul || set "PATH=%ProgramFiles%\Android\Android Studio\jbr\bin;%PATH%"

if not exist "functions\.secret.local" (
  echo functions\.secret.local is missing. See functions/README.md.
  exit /b 1
)

call npm --prefix functions run build || exit /b 1

set "IMPORT="
if exist ".emulator-data\firebase-export-metadata.json" set "IMPORT=--import=.emulator-data"
call firebase emulators:start --only functions,firestore,auth,storage --project localloot-f9c4d %IMPORT% --export-on-exit=.emulator-data
