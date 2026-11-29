@echo off
rem Fetch libwebp 1.5.0 and build it as static /MT libraries into third_party\libwebp-<arch> (needed once before build.bat).
rem Needs Visual Studio 2026 with the C++ x64 and ARM64 tools, and CMake on PATH (Windows 10+ already has curl and tar).
rem   get_libwebp.bat          x64 and arm64
rem   get_libwebp.bat arm64    one architecture
setlocal
cd /d "%~dp0"
set ARCHES=%*
if "%ARCHES%"=="" set ARCHES=x64 arm64
if not exist third_party mkdir third_party
if not exist third_party\libwebp-1.5.0 (
  curl -L -o third_party\libwebp-1.5.0.zip https://github.com/webmproject/libwebp/archive/refs/tags/v1.5.0.zip || exit /b 1
  tar -xf third_party\libwebp-1.5.0.zip -C third_party || exit /b 1
  del third_party\libwebp-1.5.0.zip
)
for %%A in (%ARCHES%) do call :one %%A || exit /b 1
exit /b 0

:one
setlocal
call "%~dp0vcenv.bat" %1 || exit /b 1
set OUT=%~dp0third_party\libwebp-%1
set BLD=%~dp0third_party\libwebp-build-%1
cmake -S "%~dp0third_party\libwebp-1.5.0" -B "%BLD%" -G "NMake Makefiles" -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded -DCMAKE_POLICY_DEFAULT_CMP0091=NEW -DBUILD_SHARED_LIBS=OFF ^
  -DWEBP_BUILD_ANIM_UTILS=OFF -DWEBP_BUILD_CWEBP=OFF -DWEBP_BUILD_DWEBP=OFF -DWEBP_BUILD_GIF2WEBP=OFF ^
  -DWEBP_BUILD_IMG2WEBP=OFF -DWEBP_BUILD_VWEBP=OFF -DWEBP_BUILD_WEBPINFO=OFF -DWEBP_BUILD_WEBPMUX=OFF ^
  -DWEBP_BUILD_EXTRAS=OFF -DWEBP_BUILD_LIBWEBPMUX=OFF "-DCMAKE_INSTALL_PREFIX=%OUT%" || exit /b 1
cmake --build "%BLD%" && cmake --install "%BLD%" || exit /b 1
rmdir /s /q "%BLD%"
echo libwebp ready in third_party\libwebp-%1
exit /b 0
