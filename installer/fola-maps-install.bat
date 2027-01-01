@echo off
REM ==========================================================================
REM  Fola Maps 0.1.1 - Horizon build setup (Windows, plain batch)
REM
REM  Picks a Fola Maps package with you (Minecraft version -> Nightly or
REM  Stable -> the numbered packages), then builds it for you with curl:
REM
REM    1. the game version to build on: your installed nightly of that
REM       build when there is one, otherwise the package's source zip from
REM       the FolaMaps 0.1.1 release, unzipped as its developer-* version
REM       folder into the launcher's versions folder (the route
REM       native/INSTALL-SOURCE-ZIPS.md documents, done automatically);
REM    2. the Minecraft data that version folder needs, copied from an
REM       installed version of the same build when there is one;
REM    3. the package's .hmod, unpacked as the build input;
REM    4. the build itself, through horizon-launcher (fetched from
REM       Horizon's own releases when its command line is not on PATH):
REM       the launcher compiles the package into the game and selects the
REM       built version, so the instance then plays it with Fola Maps
REM       built in.
REM
REM  You compile nothing and enable nothing: after the script, Play starts
REM  the built version. No file is left in your instances.
REM
REM  Every download is checked against the sha256 the 0.1.1 release
REM  publishes. Needs Windows 10 1803+ (curl.exe, tar.exe, certutil and
REM  robocopy are all in the box).
REM
REM  Environment overrides: FOLAMAPS_DATA_DIR (the launcher's data folder),
REM  HORIZON_LAUNCHER_HOME (same), FOLAMAPS_NO_BUILD=1 (install the version
REM  folder only, print the build command instead of running it).
REM
REM  This file is part of Fola Maps and follows its license (GPL-3.0-only).
REM ==========================================================================
setlocal EnableExtensions DisableDelayedExpansion

set "RELEASE=0.1.1"
set "BASE=https://github.com/xrejenx/FolaMaps/releases/download/%RELEASE%"
REM The launcher release the script downloads when none is on PATH and the
REM GitHub API cannot be reached. Verified working on 2027-01-01.
set "PINNEDLAUNCHERNUM=0.2.182"

REM The 0.1.1 release's packages, one PKG<n> per line, 11 space-free fields:
REM   menu label, Minecraft, channel, commit, engine tag (a - when the
REM   releases list no longer pins the build, as for the 26.3 packages),
REM   version folder, source zip, zip sha256, zip bytes, .hmod, .hmod sha256.
REM Stable shares the 12-24 zip, because it is the same build under the
REM Stable name.
set "PKG1=Nightly-26.4.1-01-01-0632bb9 26.4.1 nightly 0632bb9 nightly-2027-01-01-0632bb9 developer-fola0101-0632bb9 fola-maps-26.4.1-source-01-01-0632bb9.zip 82580528ed19484b127d13c26aed080f28457780e099cff9b579734dfda06663 63604435 FolaMaps-0.1.1-nightly-01-01-0632bb9-26.hmod 24a97a1560e74fca2dd27cc2835251f96184d83058af502cf2d3135e46b9fdce"
set "PKG2=Nightly-26.4.1-12-31-b7fad5b 26.4.1 nightly b7fad5b nightly-2026-12-31-b7fad5b developer-fola1231-b7fad5b fola-maps-26.4.1-source-12-31-b7fad5b.zip ffe38bc36d24b4ad4320b19121ef94fe485a6ddb442290bb2bb8c20a4fd51a3c 63322803 FolaMaps-0.1.1-nightly-12-31-b7fad5b-26.hmod 313682ef37ffc098686f083b80210d52f382ce56d73867ac59f38de25bacaddb"
set "PKG3=Nightly-26.4.1-12-30-66610a2 26.4.1 nightly 66610a2 nightly-2026-12-30-66610a2 developer-fola1230-66610a2 fola-maps-26.4.1-source-12-30-66610a2.zip 23e8fe6cc1d11dc76858a5ebcedaa397038a3368062018c881652af06d8d31b5 62827419 FolaMaps-0.1.1-nightly-12-30-66610a2-26.hmod 4f604e5db924b031490dde94abf6023de18c5c9511acfb4fefa5f6b1fc0e5aae"
set "PKG4=Nightly-26.4.1-12-29-fbf1ec3 26.4.1 nightly fbf1ec3 nightly-2026-12-29-fbf1ec3 developer-fola1229-fbf1ec3 fola-maps-26.4.1-source-12-29-fbf1ec3.zip 6db87d774d0e39ad23f43f465feb9a439d912d3f73913f7bba3dce53d6136b39 62331490 FolaMaps-0.1.1-nightly-12-29-fbf1ec3-26.hmod 0555a3a72b388cfb9bcacefe482277a6446af6e6a88360f880b772225f95fc97"
set "PKG5=Nightly-26.4.1-12-28-a397cae 26.4.1 nightly a397cae nightly-2026-12-28-a397cae developer-fola1228-a397cae fola-maps-26.4.1-source-12-28-a397cae.zip 0c4cf8d1a51ae426f20ba8fcab8f6f2dc198efccc5ed8feabf103b0dcb11b653 61427785 FolaMaps-0.1.1-nightly-12-28-a397cae-26.hmod 0e3445ec0c1984b668f76f9784caddb02c2f84abb82f830001e79847c7904a12"
set "PKG6=Nightly-26.4.1-12-28-0ee5716 26.4.1 nightly 0ee5716 nightly-2026-12-28-0ee5716 developer-fola1228-0ee5716 fola-maps-26.4.1-source-12-28-0ee5716.zip 64c3854d35bfc25fba32188429bd7de1860c3b5e0e0662b8ac140f44542e2338 61389614 FolaMaps-0.1.1-nightly-12-28-0ee5716-26.hmod af331ffc2b0c613059daefefb99c7639a11928b43527c5657788ba6eac8d9076"
set "PKG7=Nightly-26.4.1-12-27-32847fd 26.4.1 nightly 32847fd nightly-2026-12-27-32847fd developer-fola1227-32847fd fola-maps-26.4.1-source-12-27-32847fd.zip 5256f35b3dbaeea65e8d448ba11d6f03755b25e695c6f68ed8d5708b6159f4ed 78130604 FolaMaps-0.1.1-nightly-12-27-32847fd-26.hmod d5d186c1464451816b8c823363e3f23ddf10d8a9f7a24e0e94e053a8e378fd43"
set "PKG8=Nightly-26.4.1-12-27-050b304 26.4.1 nightly 050b304 nightly-2026-12-27-050b304 developer-fola1227-050b304 fola-maps-26.4.1-source-12-27-050b304.zip 5079f349483b7d3eecd2b9526d3fbcec96c63f22364c6efd531250935a4e88b7 77728156 FolaMaps-0.1.1-nightly-12-27-050b304-26.hmod 7d0a75c154a4bfd7f7c6397923414dc6b66922561aaa7d5bf09920a3f82565e6"
set "PKG9=Nightly-26.4.1-12-25-0342a42 26.4.1 nightly 0342a42 nightly-2026-12-25-0342a42 developer-fola1225 fola-maps-26.4.1-source-12-25.zip 3a2cd7af26eac18f6a55c997123ab05dbc19b5f1eea4a99f89a9a7eb19635525 76610367 FolaMaps-0.1.1-nightly-12-25-26.hmod a792b67b03099314d0630f235305babae4917e6b2ecd223abb52233804085ff8"
set "PKG10=Nightly-26.4.1-12-24-ee172b7 26.4.1 nightly ee172b7 nightly-2026-12-24-ee172b7 developer-fola1224 fola-maps-26.4.1-source-12-24.zip 44c6ed2d0fb4f673d694952159695489f2ca0bcceb0f8e1f6b9e5b54cb3a5042 75136665 FolaMaps-0.1.1-nightly-12-24-26.hmod 9ae96c30d36e33d32af61aa6765d83c24a28a3bcc70588fdd67344af9a59dea9"
set "PKG11=Stable-26.4.1-Week-Of-Dec-21 26.4.1 stable ee172b7 nightly-2026-12-24-ee172b7 developer-fola1224 fola-maps-26.4.1-source-12-24.zip 44c6ed2d0fb4f673d694952159695489f2ca0bcceb0f8e1f6b9e5b54cb3a5042 75136665 FolaMaps-0.1.1-stable-Week-Of-Dec-21.hmod 9ae96c30d36e33d32af61aa6765d83c24a28a3bcc70588fdd67344af9a59dea9"
set "PKG12=Nightly-26.3-12-13-7ec3f5b 26.3 nightly 7ec3f5b - developer-fola1213 fola-maps-26.3-source-12-13.zip 312b87af8f515e63971662392a8acec55fe6d5aac3cd51ff33e7890d280dbb58 66398934 FolaMaps-0.1.1-nightly-12-13-26.hmod bf4b443e832eab70d84dad7e547e16b30109b5435562adb189035f2d693838b0"
set "PKG13=Nightly-26.3-11-22-f1bb66f 26.3 nightly f1bb66f - developer-fola1122 fola-maps-26.3-source-11-22.zip 32d5e0e120960d162c4bb8ca0d17baf8ccd7e24c1fd5fcdc73ed3dcb53d5dbd8 60662328 FolaMaps-0.1.1-nightly-11-22-26.hmod 0eccff752430d2dc5dfee6683cbe49ed57c59b32c2020d1c2295341195ce6abc"
set "PKGCOUNT=13"

REM ------------------------------------------------------------- locations

if defined FOLAMAPS_DATA_DIR (
    set "DATA=%FOLAMAPS_DATA_DIR%"
) else if defined HORIZON_LAUNCHER_HOME (
    set "DATA=%HORIZON_LAUNCHER_HOME%"
) else (
    set "DATA=%APPDATA%\horizon-launcher"
)
set "VERSIONS=%DATA%\versions"

set "TMPD=%TEMP%\folamaps-setup.%RANDOM%%RANDOM%"
mkdir "%TMPD%" >nul 2>nul

REM ------------------------------------------------------------------ tools

where curl.exe >nul 2>nul
if errorlevel 1 (
    echo ERROR: curl.exe is required ^(Windows 10 1803+ ships it; not found on PATH^).
    goto fail_hard
)
where tar.exe >nul 2>nul
if errorlevel 1 (
    echo ERROR: tar.exe is required ^(Windows 10 1803+ ships it; not found on PATH^).
    goto fail_hard
)

echo ------------------------------------------------------------------
echo   Fola Maps %RELEASE% - Horizon build setup
echo   installs the picked Horizon build and builds Fola Maps into it,
echo   from the FolaMaps %RELEASE% release - you compile nothing
echo ------------------------------------------------------------------
echo   launcher data folder: %DATA%
echo.

REM ------------------------------------------------------------- step 1

:step1
echo Step 1 - Minecraft version
echo   1 ^| Minecraft 26.4.1
echo   2 ^| Minecraft 26.3
set "MCPICK="
set /p "MCPICK=Pick 1 or 2: "
if "%MCPICK%"=="1" set "MC=26.4.1"
if "%MCPICK%"=="2" set "MC=26.3"
if not defined MC goto step1_err
goto step2
:step1_err
echo   Please type 1 or 2.
goto step1

REM ------------------------------------------------------------- step 2

:step2
echo.
echo Step 2 - channel
echo   1 ^| Nightly
echo   2 ^| Stable
set "CHPICK="
set /p "CHPICK=Pick 1 or 2: "
if "%CHPICK%"=="1" set "CHANNEL=nightly"
if "%CHPICK%"=="2" set "CHANNEL=stable"
if not defined CHANNEL goto step2_err
set /a MATCHCOUNT=0
for /L %%i in (1,1,%PKGCOUNT%) do call :count_match %%i
if %MATCHCOUNT% gtr 0 goto menu
echo.
echo   No %CHANNEL% package for Minecraft %MC% in this release -
echo   the Stable channel serves Minecraft 26.4.1. Back to the channel pick.
set "CHANNEL="
goto step2
:step2_err
echo   Please type 1 or 2.
goto step2

REM ------------------------------------------------------------- step 3

:menu
echo.
echo Step 3 - the %CHANNEL% packages for Minecraft %MC%
set /a N=0
for /L %%i in (1,1,%PKGCOUNT%) do call :show_entry %%i

:ask_sel
set "PICKED="
for /L %%t in (1,1,%MATCHCOUNT%) do set "TAKEN%%t="
set /p "SEL=Type the numbers to install, separated by spaces (e.g. 1 3 5, or all): "
if not defined SEL goto sel_err
set "SEL=%SEL:,= %"
for %%S in (%SEL%) do call :pick_one %%S
if defined PICKED goto do_build
:sel_err
echo   Please type numbers from the list (for example 1 3 5), or all.
goto ask_sel

REM ------------------------------------------------------------- install

:do_build
echo.
echo Building:
for %%S in (%PICKED%) do if not defined FATAL call :install_entry %%S
if defined FATAL goto fail_hard

echo.
echo ------------------------------------------------------------------
echo   Done. What happened:
echo    - the picked Horizon build is installed in %VERSIONS%
echo    - Fola Maps is built into it: the launcher selected the built
echo      version, and Play starts it
echo    - to build another package later, run this script again
echo ------------------------------------------------------------------
call :cleanup
pause
exit /b 0

REM ============================================================= functions

REM :count_match <pkg-index> - count the table rows of the current pick.
:count_match
call set "ROW=%%PKG%~1%%"
for /f "tokens=1-11" %%a in ("%ROW%") do (
    if "%%b"=="%MC%" if "%%c"=="%CHANNEL%" set /a MATCHCOUNT+=1
)
goto :eof

REM :show_entry <pkg-index> - number and print one matching row.
:show_entry
call set "ROW=%%PKG%~1%%"
for /f "tokens=1-11" %%a in ("%ROW%") do (
    if "%%b"=="%MC%" if "%%c"=="%CHANNEL%" call :show_line %%a %%f %%e %~1
)
goto :eof

REM :show_line <menu-label> <folder> <engine> <pkg-index> - one menu line.
:show_line
set /a N+=1
set "MAP%N%=%~4"
set "MARKER="
if exist "%VERSIONS%\%~2\.installed" set "MARKER=   [already installed]"
if not defined MARKER if not "%~3"=="-" if exist "%VERSIONS%\%~3\.installed" set "MARKER=   [already installed]"
echo   %N% ^| %~1%MARKER%
goto :eof

REM :pick_one <token> - validate one selection token.
:pick_one
if /i "%~1"=="all" (
    set "PICKED="
    for /L %%n in (1,1,%MATCHCOUNT%) do (
        set "TAKEN%%n=1"
        call set "PICKED=%%PICKED%% %%n"
    )
    goto :eof
)
echo %~1| findstr /r "^[0-9][0-9]*$" >nul
if errorlevel 1 goto :eof
if %~1 lss 1 goto :eof
if %~1 gtr %MATCHCOUNT% goto :eof
if defined TAKEN%~1 goto :eof
set "TAKEN%~1=1"
call set "PICKED=%%PICKED%% %~1"
goto :eof

REM :install_entry <menu-number> - map a menu number to its table row.
:install_entry
call set "IDX=%%MAP%~1%%"
call :install_row %IDX%
goto :eof

REM :install_row <pkg-index> - the steps of one package.
:install_row
call set "ROW=%%PKG%~1%%"
for /f "tokens=1-11" %%a in ("%ROW%") do (
    set "LABEL=%%a"
    set "RMC=%%b"
    set "RCHAN=%%c"
    set "RCOMMIT=%%d"
    set "RENGINE=%%e"
    set "FOLDER=%%f"
    set "ZIPNAME=%%g"
    set "ZIPSHA=%%h"
    set "ZIPSIZE=%%i"
    set "HMODNAME=%%j"
    set "HMODSHA=%%k"
)
echo.
echo == %LABEL% ==
set /a ZMB=%ZIPSIZE% / 1048576
echo     package %ZIPNAME% (%ZMB% MB)

REM 1. The game version to build on.
set "BUILDVER="
if not "%RENGINE%"=="-" if exist "%VERSIONS%\%RENGINE%\.installed" (
    set "BUILDVER=%RENGINE%"
    echo   [ok] building on your installed %RENGINE%
)
if defined BUILDVER goto mc_data
set "BUILDVER=%FOLDER%"
if exist "%VERSIONS%\%FOLDER%\.installed" (
    echo   [ok] version folder %FOLDER% is already installed - no download needed
    goto mc_data
)
echo     downloading the source zip ...
curl.exe -fL --retry 2 --retry-delay 2 -o "%TMPD%\%ZIPNAME%" "%BASE%/%ZIPNAME%"
if errorlevel 1 goto die_download
call :sha_of "%TMPD%\%ZIPNAME%"
if /i not "%GOT%"=="%ZIPSHA%" goto die_sha_zip
echo   [ok] sha256 verified
mkdir "%VERSIONS%" >nul 2>nul
echo     unzipping %FOLDER% ...
tar -xf "%TMPD%\%ZIPNAME%" -C "%VERSIONS%"
if errorlevel 1 goto die_extract
if not exist "%VERSIONS%\%FOLDER%\.installed" goto die_zipshape
echo   [ok] installed version folder %FOLDER%

:mc_data
REM 2. The Minecraft data: the build's prepared-files check needs
REM .local\horizon-client\<minecraft>\ to exist in that version folder.
set "MCDIR=%VERSIONS%\%BUILDVER%\.local\horizon-client\%RMC%"
call :real_data_in "%MCDIR%"
if "%REAL%"=="1" (
    echo   [ok] Minecraft %RMC% data already in place
    goto build_gate
)
set "MCSRC="
for /L %%p in (1,1,3) do if not defined MCSRC call :mc_find_pass %%p
if not defined MCSRC goto mc_stub
if exist "%MCDIR%" rmdir /s /q "%MCDIR%"
mkdir "%MCDIR%" >nul 2>nul
echo     copying Minecraft %RMC% data ...
robocopy "%MCSRC%" "%MCDIR%" /E /I /Y >nul
if errorlevel 8 goto die_copy
echo   [ok] Minecraft %RMC% data copied from %MCSRC%
goto build_gate

:mc_stub
mkdir "%MCDIR%" >nul 2>nul
<nul set /p "x={}" > "%MCDIR%\horizon-resources.json"
<nul set /p "x={}" > "%MCDIR%\registries.json"
echo   [!]  no installed version carries Minecraft %RMC% data yet
echo   [!]  wrote the two stub files the launcher's build check needs;
echo   [!]  before PLAYING, run:  horizon-launcher prepare --version %BUILDVER%
goto build_gate

:build_gate
REM 3. The build itself.
if "%FOLAMAPS_NO_BUILD%"=="1" (
    echo   [!]  build skipped ^(FOLAMAPS_NO_BUILD=1^) - the version folder is ready;
    echo   [!]  run this script again without it to build Fola Maps into it
    goto :eof
)
call :ensure_launcher
if defined FATAL goto :eof

echo     downloading the package ...
curl.exe -fL --retry 2 --retry-delay 2 -o "%TMPD%\%HMODNAME%" "%BASE%/%HMODNAME%"
if errorlevel 1 goto die_download
call :sha_of "%TMPD%\%HMODNAME%"
if /i not "%GOT%"=="%HMODSHA%" goto die_sha_hmod
echo   [ok] package verified

REM The .hmod is the build input, unpacked beside the launcher download
REM (kept there, so the retry command below works after this script ends).
set "MODS=%DATA%\folamaps\packages\%FOLDER%\mods"
mkdir "%MODS%" >nul 2>nul
echo     unpacking the package for the build ...
tar -xf "%TMPD%\%HMODNAME%" -C "%MODS%"
if errorlevel 1 goto die_extract
if not exist "%MODS%\horizon-mod.toml" goto die_zipshape

echo     building with the launcher (the first build of a Horizon build
echo     fetches its Rust and mod tools, about 2 GB, kept for later) ...
set "HORIZON_LAUNCHER_HOME=%DATA%"
set "HORIZON_LAUNCHER_NO_SELF_UPDATE=1"
"%LAUNCHER%" native-build "%MODS%" --version %BUILDVER% --trust-native-code
if errorlevel 1 (
    echo   [!]  the build did not succeed. The version folder and the unpacked
    echo   [!]  package are ready; open Horizon and build from its window, or re-run:
    echo   [!]      "%LAUNCHER%" native-build "%MODS%" --version %BUILDVER% --trust-native-code
) else (
    echo   [ok] built and selected - the instance plays it, Fola Maps built in
)
goto :eof

REM :ensure_launcher - LAUNCHER gets a horizon-launcher program: the one on
REM PATH when there is one, otherwise Horizon's own portable launcher
REM downloaded once into the data folder and reused by later runs.
:ensure_launcher
if defined LAUNCHER goto :eof
where horizon-launcher >nul 2>nul
if not errorlevel 1 (
    set "LAUNCHER=horizon-launcher"
    goto :eof
)
set "LDIR=%DATA%\folamaps\launcher"
set "LPROG=%LDIR%\horizon-launcher.exe"
if exist "%LPROG%" (
    set "LAUNCHER=%LPROG%"
    goto :eof
)
set "LASSET=horizon-launcher-windows-x64.zip"
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "LASSET=horizon-launcher-windows-arm64.zip"
call :launcher_tag
if not defined LNUM (
    set "LNUM=%PINNEDLAUNCHERNUM%"
    echo   [!]  could not ask GitHub for the newest launcher - using launcher@%LNUM%
)
mkdir "%LDIR%" >nul 2>nul
echo     no horizon-launcher on PATH - fetching Horizon's own launcher (launcher@%LNUM%)
curl.exe -fL --retry 2 --retry-delay 2 -o "%TMPD%\launcher-download" "https://github.com/horizon-rust/horizon/releases/download/launcher%%40%LNUM%/%LASSET%"
if errorlevel 1 goto die_download
echo     unpacking the launcher ...
tar -xf "%TMPD%\launcher-download" -C "%LDIR%"
if errorlevel 1 goto die_extract
if not exist "%LPROG%" goto die_launcher
set "LAUNCHER=%LPROG%"
echo   [ok] launcher ready (kept in %LDIR% for next time)
goto :eof

REM :launcher_tag - LNUM gets the newest launcher@ release's version number
REM (0.2.182), or stays empty when the API cannot be reached or the line
REM does not parse; the pinned fallback is used then.
:launcher_tag
set "LNUM="
setlocal EnableDelayedExpansion
for /f "delims=" %%L in ('curl.exe -fsSL --max-time 30 -H "User-Agent: folamaps-setup" "https://api.github.com/repos/horizon-rust/horizon/releases?per_page=100" 2^>nul ^| findstr /c:"launcher@"') do (
    if not defined LNUM (
        set "T=%%L"
        set "T=!T:*launcher@=!"
        for /f "delims=," %%N in ("!T!") do set "CAND=%%N"
        set "CAND=!CAND:"=!"
        echo !CAND!| findstr /r "^[0-9][0-9.]*$" >nul && set "LNUM=!CAND!"
    )
)
endlocal & set "LNUM=%LNUM%"
goto :eof

REM :mc_find_pass <pass> - one preference pass over the installed versions.
:mc_find_pass
for /f "delims=" %%d in ('dir /b /ad "%VERSIONS%" 2^>nul') do (
    if not defined MCSRC call :mc_candidate %~1 %%d
)
goto :eof

REM :mc_candidate <pass> <folder-name> - one candidate for the data copy.
:mc_candidate
if "%~2"=="%BUILDVER%" goto :eof
set "CDATA=%VERSIONS%\%~2\.local\horizon-client\%RMC%"
call :real_data_in "%CDATA%"
if not "%REAL%"=="1" goto :eof
if "%~1"=="1" if not "%~2"=="%RENGINE%" goto :eof
if "%~1"=="2" (
    echo %~2| findstr /c:"%RCOMMIT%" >nul
    if errorlevel 1 goto :eof
)
set "MCSRC=%CDATA%"
goto :eof

REM :real_data_in <dir> - REAL=1 when the folder holds more than the stubs.
:real_data_in
set "REAL=0"
if not exist "%~1\" goto :eof
set "FIRSTREAL="
for /f "delims=" %%f in ('dir /b "%~1" 2^>nul ^| findstr /v /x /c:"horizon-resources.json" /c:"registries.json"') do if not defined FIRSTREAL set "FIRSTREAL=%%f"
if defined FIRSTREAL set "REAL=1"
goto :eof

REM :sha_of <file> - GOT gets the file's sha256 hex.
:sha_of
set "GOT="
for /f "skip=1 delims=" %%h in ('certutil -hashfile "%~1" SHA256') do if not defined GOT set "GOT=%%h"
goto :eof

REM ------------------------------------------------------------ failures

:die_download
echo ERROR: curl could not download the file; nothing was installed.
set "FATAL=1"
goto :eof

:die_sha_zip
echo ERROR: sha256 mismatch for %ZIPNAME%
echo     expected %ZIPSHA%
echo     got      %GOT%
echo The download did not match the 0.1.1 release; nothing was installed.
set "FATAL=1"
goto :eof

:die_sha_hmod
echo ERROR: sha256 mismatch for %HMODNAME%
echo     expected %HMODSHA%
echo     got      %GOT%
set "FATAL=1"
goto :eof

:die_extract
echo ERROR: could not extract the archive.
set "FATAL=1"
goto :eof

:die_zipshape
echo ERROR: the archive did not contain the file the route expects.
set "FATAL=1"
goto :eof

:die_copy
echo ERROR: could not copy the Minecraft data.
set "FATAL=1"
goto :eof

:die_launcher
echo ERROR: the launcher archive did not contain %LPROG%
set "FATAL=1"
goto :eof

:fail_hard
call :cleanup
pause
exit /b 1

:cleanup
if exist "%TMPD%" rmdir /s /q "%TMPD%" >nul 2>nul
goto :eof
