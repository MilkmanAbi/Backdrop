@echo off
rem build-tests.bat [x64|arm64]: build the test executables for one architecture (default: this PC's) into tests\.
rem desktop-smoke.exe needs blur_*.h, which build.bat generates.
setlocal
set ARCH=%~1
if "%ARCH%"=="" (if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" (set ARCH=arm64) else (set ARCH=x64))
call "%~dp0..\vcenv.bat" %ARCH% || exit /b 1
cd /d "%~dp0.."
set WEBP=third_party\libwebp-%ARCH%
cl /nologo /utf-8 /O2 /MT /EHsc /std:c++17 /W3 /DUNICODE /D_UNICODE /I%WEBP%\include tests\media-smoke.cpp /Fe:tests\media-smoke.exe /link user32.lib /LIBPATH:%WEBP%\lib || exit /b 1
cl /nologo /utf-8 /O2 /MT /EHsc /std:c++17 /W3 /DUNICODE /D_UNICODE tests\filter-tests.cpp /Fe:tests\filter-tests.exe /link user32.lib || exit /b 1
cl /nologo /utf-8 /O2 /MT /EHsc /std:c++17 /W3 /DUNICODE /D_UNICODE tests\blur-tests.cpp filter.cpp /Fe:tests\blur-tests.exe /link user32.lib || exit /b 1
cl /nologo /utf-8 /O2 /Zi /MT /EHsc /std:c++17 /W3 /DUNICODE /D_UNICODE /I%WEBP%\include tests\desktop-smoke.cpp convert.cpp blur.cpp filter.cpp panel.cpp theme.cpp /Fe:tests\desktop-smoke.exe /link /DEBUG /INCREMENTAL:NO /MAP:tests\desktop-smoke.map /LIBPATH:%WEBP%\lib || exit /b 1
del /q *.obj 2>nul
exit /b 0
