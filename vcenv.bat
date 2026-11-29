@echo off
rem vcenv.bat x64|arm64: set up the Visual Studio 2026 C++ environment that builds for that architecture on this PC
rem (native, or the matching cross compiler). Called by build.bat and get_libwebp.bat.
set VCVARSALL=C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvarsall.bat
set HOSTARCH=x64
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" set HOSTARCH=arm64
if /i "%~1"=="%HOSTARCH%" (set VCTARGET=%~1) else (set VCTARGET=%HOSTARCH%_%~1)
call "%VCVARSALL%" %VCTARGET% >nul 2>nul || (echo Visual Studio C++ tools for %~1 are missing. & exit /b 1)
exit /b 0
