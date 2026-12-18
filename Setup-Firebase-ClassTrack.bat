@echo off
setlocal
title Setup Firebase for ClassTrack

echo ==========================================
echo Firebase setup for ClassTrack
echo ==========================================
echo.

rem Use the folder where this file is located.
cd /d "%~dp0"

if not exist "pubspec.yaml" (
    echo This file is not inside a Flutter project folder.
    echo Put Setup-Firebase-ClassTrack.bat next to pubspec.yaml, then run it again.
    echo.
    pause
    exit /b 1
)

where node >nul 2>nul
if errorlevel 1 (
    echo Node.js is not installed or is not in PATH.
    echo Install Node.js LTS first, close this window, and run the file again.
    echo.
    pause
    exit /b 1
)

where npm >nul 2>nul
if errorlevel 1 (
    echo npm was not found. Reinstall Node.js LTS, then run this file again.
    echo.
    pause
    exit /b 1
)

where flutter >nul 2>nul
if errorlevel 1 (
    echo Flutter is not installed or is not in PATH.
    echo Install Flutter and add it to PATH, then run this file again.
    echo.
    pause
    exit /b 1
)

where dart >nul 2>nul
if errorlevel 1 (
    echo Dart was not found. Check your Flutter installation and PATH.
    echo.
    pause
    exit /b 1
)

echo [1/6] Installing Firebase CLI...
call npm install -g firebase-tools
if errorlevel 1 goto :failed

echo.
echo [2/6] Signing in to Firebase...
echo A browser window will open. Choose the Google account that owns your Firebase project.
call firebase login
if errorlevel 1 goto :failed

echo.
echo [3/6] Listing your Firebase projects...
call firebase projects:list
if errorlevel 1 goto :failed

echo.
echo [4/6] Installing FlutterFire CLI...
call dart pub global activate flutterfire_cli
if errorlevel 1 goto :failed

set "PATH=%PATH%;%LOCALAPPDATA%\Pub\Cache\bin"

echo.
echo [5/6] Adding Firebase packages to the Flutter project...
call flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage
if errorlevel 1 goto :failed

echo.
echo [6/6] Connecting this Flutter project to Firebase...
echo Choose your existing Firebase project and the platforms you use.
echo For this assignment, Android is the main platform.
call flutterfire configure
if errorlevel 1 goto :failed

echo.
echo ==========================================
echo Firebase setup finished.
echo Check that lib\firebase_options.dart was created.
echo Then run: flutter run
echo ==========================================
echo.
pause
exit /b 0

:failed
echo.
echo ==========================================
echo Setup stopped because a command failed.
echo Take a screenshot of this window and send it to Muse.
echo ==========================================
echo.
pause
exit /b 1
