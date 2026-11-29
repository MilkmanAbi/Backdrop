@echo off
rem Build backdrop.exe for x64 and ARM64 (static CRT + static libwebp, no runtime dependencies) into out\<arch>\, then
rem one installer per architecture with Inno Setup 6: dist\Backdrop-Setup-<version>-x64.exe and -arm64.exe.
rem Everything except user32/kernel32/magnification is delay-loaded: a sign-in colour filter goes on before the rest loads.
rem Run get_libwebp.bat once first.
rem   build.bat           release build, both architectures, both installers
rem   build.bat exe       release backdrop.exe only (no installers)
rem   build.bat log       build with logging to %TEMP%\backdrop.log
rem   build.bat blurtest  logging build whose blur overlay shows up in screenshots and freezes after one frame
rem   build.bat blurdump  logging build that writes the overlay to %TEMP%\blurdump_*.raw when %TEMP%\blurdump.req exists
rem   build.bat <mode> x64|arm64   one architecture only (e.g. build.bat exe arm64, or build.bat "" arm64)
setlocal
cd /d "%~dp0"
set MODE=%~1
set ARCHES=%~2
if "%ARCHES%"=="" set ARCHES=x64 arm64
set DEFS=/DUNICODE /D_UNICODE
if /i "%MODE%"=="log" set DEFS=%DEFS% /DVW_LOG
if /i "%MODE%"=="blurtest" set DEFS=%DEFS% /DVW_LOG /DVW_BLURTEST
if /i "%MODE%"=="blurdump" set DEFS=%DEFS% /DVW_LOG /DVW_BLURDUMP
for %%A in (%ARCHES%) do call :one %%A || exit /b 1
if not "%MODE%"=="" exit /b 0
set ISCC=C:\Program Files (x86)\Inno Setup 6\ISCC.exe
if not exist "%ISCC%" (
  echo Inno Setup 6 is required to build the installers. Use build.bat exe for the core only.
  exit /b 1
)
for %%A in (%ARCHES%) do "%ISCC%" /Q /DArch=%%A setup.iss || exit /b 1
exit /b 0

:one
setlocal
call "%~dp0vcenv.bat" %1 || exit /b 1
set OUT=out\%1
set WEBP=third_party\libwebp-%1
if not exist "%WEBP%\lib" (echo %WEBP% is missing: run get_libwebp.bat %1 first. & exit /b 1)
if not exist "%OUT%" mkdir "%OUT%"
rc /nologo /fo "%OUT%\backdrop.res" backdrop.rc || exit /b 1
rem blur.hlsl -> blur_vs.h / blur_psh.h / blur_psv.h / blur_psd.h (precompiled, so no shader compiler is needed at run time)
fxc /nologo /T vs_4_0 /E VS /Vn g_vs /Fh blur_vs.h blur.hlsl >nul || exit /b 1
fxc /nologo /T ps_4_0 /E PSH /Vn g_psh /Fh blur_psh.h blur.hlsl >nul || exit /b 1
fxc /nologo /T ps_4_0 /E PSV /Vn g_psv /Fh blur_psv.h blur.hlsl >nul || exit /b 1
fxc /nologo /T ps_4_0 /E PSD /Vn g_psd /Fh blur_psd.h blur.hlsl >nul || exit /b 1
cl /nologo /utf-8 /O2 /GL /MT /EHsc /std:c++17 /W3 /Gy /Gw %DEFS% /I%WEBP%\include /Fo%OUT%\ ^
   backdrop.cpp blur.cpp convert.cpp filter.cpp panel.cpp theme.cpp %OUT%\backdrop.res /Fe:%OUT%\backdrop.exe ^
   /link /SUBSYSTEM:WINDOWS /LTCG /OPT:REF /OPT:ICF /MANIFEST:NO /LIBPATH:%WEBP%\lib ^
   delayimp.lib /DELAYLOAD:mfplat.dll /DELAYLOAD:mfreadwrite.dll /DELAYLOAD:d3d11.dll /DELAYLOAD:dxgi.dll /DELAYLOAD:dcomp.dll /DELAYLOAD:d2d1.dll ^
   /DELAYLOAD:dwrite.dll /DELAYLOAD:windowscodecs.dll /DELAYLOAD:comdlg32.dll /DELAYLOAD:comctl32.dll /DELAYLOAD:wtsapi32.dll ^
   /DELAYLOAD:dwmapi.dll /DELAYLOAD:uxtheme.dll /DELAYLOAD:secur32.dll /DELAYLOAD:api-ms-win-shcore-scaling-l1-1-1.dll /DELAYLOAD:shell32.dll ^
   /DELAYLOAD:oleaut32.dll /DELAYLOAD:ole32.dll || exit /b 1
del /q "%OUT%\*.obj" "%OUT%\backdrop.res" 2>nul
exit /b 0
