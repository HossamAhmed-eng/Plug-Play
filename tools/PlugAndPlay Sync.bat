@echo off
title PlugAndPlay Sync
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Interface\AddOns\PlugAndPlay\Tools\Sync.ps1" -WowRoot "%~dp0."
pause
