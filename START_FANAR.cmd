@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Fanar - SysPet Local
pushd "%~dp0" || goto foldererror
if not exist "run-local.sh" goto extract
if not exist "config.env" goto extract
where wsl.exe >nul 2>nul
if errorlevel 1 goto missing
echo Starting Fanar directly in Ubuntu ...
wsl.exe --exec /usr/bin/grep -qx ID=ubuntu /etc/os-release >nul 2>nul
if "%errorlevel%"=="0" goto defaultUbuntu
set "FANAR_DISTRO=Ubuntu"
wsl.exe -d Ubuntu --exec /usr/bin/grep -qx ID=ubuntu /etc/os-release >nul 2>nul
if "%errorlevel%"=="0" goto namedUbuntu
set "FANAR_DISTRO=Ubuntu-26.04"
wsl.exe -d Ubuntu-26.04 --exec /usr/bin/grep -qx ID=ubuntu /etc/os-release >nul 2>nul
if "%errorlevel%"=="0" goto namedUbuntu
set "FANAR_DISTRO=Ubuntu-24.04"
wsl.exe -d Ubuntu-24.04 --exec /usr/bin/grep -qx ID=ubuntu /etc/os-release >nul 2>nul
if "%errorlevel%"=="0" goto namedUbuntu
set "FANAR_DISTRO=Ubuntu-22.04"
wsl.exe -d Ubuntu-22.04 --exec /usr/bin/grep -qx ID=ubuntu /etc/os-release >nul 2>nul
if "%errorlevel%"=="0" goto namedUbuntu
goto diagnose
:defaultUbuntu
echo Starting Fanar in the default Ubuntu distribution ...
wsl.exe --exec /bin/bash ./run-local.sh
if "%errorlevel%"=="0" goto done
goto failed
:namedUbuntu
echo Starting Fanar in %FANAR_DISTRO% ...
wsl.exe -d %FANAR_DISTRO% --exec /bin/bash ./run-local.sh
:result
if "%errorlevel%"=="0" goto done
:failed
echo The launcher returned an error. Read the first error above.
goto done
:diagnose
echo Distributions registered for your current Windows account:
wsl.exe --list --verbose
echo Use the Windows account where you installed Ubuntu.
echo If Ubuntu is listed under a different name, open CMD here and run:
echo wsl.exe -d DISTRO_NAME --exec /bin/bash ./run-local.sh
echo Replace DISTRO_NAME with its exact name in the list.
echo If no Ubuntu is installed, use the instructions at https://learn.microsoft.com/windows/wsl/install
goto done
:missing
echo Windows cannot find wsl.exe. See https://learn.microsoft.com/windows/wsl/install
goto done
:extract
echo Use Extract All first. Keep this file inside SysPet next to the scripts folder.
:done
popd
:foldererror
pause
endlocal
