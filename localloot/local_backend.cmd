@rem Hides the commands themselves
@echo off
rem Runs the Firebase backend on this computer. See functions/README.md.
rem Keeps changed settings inside this script
setlocal
rem Goes to the folder of this file
cd /d "%~dp0"
rem Makes sure Node and npm can be found
set "PATH=%ProgramFiles%\nodejs;%APPDATA%\npm;%PATH%"
rem Uses Android Studio's Java when there is no other
where java >nul 2>nul || set "PATH=%ProgramFiles%\Android\Android Studio\jbr\bin;%PATH%"

rem When the file with the Gemini key is missing
if not exist "functions\.secret.local" (
  rem Says what is missing
  echo functions\.secret.local is missing. See functions/README.md.
  rem Stops with an error
  exit /b 1
)

rem Builds the backend; stops if that fails
call npm --prefix functions run build || exit /b 1

rem No saved data yet
set "IMPORT="
rem Uses saved data from last time
if exist ".emulator-data\firebase-export-metadata.json" set "IMPORT=--import=.emulator-data"
rem Starts the local servers and saves the data at the end
call firebase emulators:start --only functions,firestore,auth,storage --project localloot-f9c4d %IMPORT% --export-on-exit=.emulator-data
