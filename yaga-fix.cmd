@echo off
title YagaEngine No-CD Fix

echo.
echo YagaEngine No-CD Fix
echo --------------------
echo.
echo This will patch a supported game's yagasound.dll.
echo An original backup will be created.
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0yaga-fix.ps1"

echo.
pause