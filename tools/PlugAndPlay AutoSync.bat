@echo off
title PlugAndPlay AutoSync - leave open while playing
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Interface\AddOns\PlugAndPlay\Tools\Sync.ps1" -WowRoot "%~dp0." -Watch
pause
