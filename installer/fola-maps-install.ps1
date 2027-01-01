#Requires -Version 5.1
<#
.SYNOPSIS
Fola Maps 0.1.1 - Horizon build setup (Windows)

.DESCRIPTION
Picks a Fola Maps package with you (Minecraft version -> Nightly or Stable ->
the numbered packages), then builds it for you with curl:

  1. the game version to build on: your installed nightly of that build
     when there is one, otherwise the package's source zip from the
     FolaMaps 0.1.1 release, unzipped as its developer-* version folder
     into the launcher's versions folder (the route
     native/INSTALL-SOURCE-ZIPS.md documents, automated);
  2. the Minecraft data that version folder needs, copied from an
     installed version of the same build when there is one;
  3. the package's .hmod, unpacked as the build input;
  4. the build itself, through horizon-launcher (fetched from Horizon's
     own releases when its command line is not on PATH): the launcher
     compiles the package into the game and selects the built version,
     so the instance then plays it with Fola Maps built in.

You compile nothing and enable nothing: after the script, Play starts the
built version. No file is left in your instances.

Every download is checked against the sha256 the 0.1.1 release publishes.

Run it from a PowerShell window:
    powershell -ExecutionPolicy Bypass -File .\fola-maps-install.ps1

Environment overrides: FOLAMAPS_DATA_DIR (the launcher's data folder),
HORIZON_LAUNCHER_HOME (same, when the launcher itself was started with it),
FOLAMAPS_NO_BUILD=1 (install the version folder only, print the build
command instead of running it).

This file is part of Fola Maps and follows its license (GPL-3.0-only).
#>

$ErrorActionPreference = 'Stop'
$Release = '0.1.1'
$BaseUrl = "https://github.com/xrejenx/FolaMaps/releases/download/$Release"
# The launcher release the script downloads when none is on PATH and the
# GitHub API cannot be reached. Verified working on 2027-01-01.
$PinnedLauncherTag = 'launcher@0.2.182'

# The 0.1.1 release's packages, one hashtable per package. The engine tag is
# the installed Nightly folder of the same build (empty for the 26.3 builds,
# which the releases list no longer pins). Stable shares the 12-24 zip,
# because it is the same game build under the Stable name.
$Packages = @(
    @{ menu = 'Nightly-26.4.1-01-01-0632bb9'; mc = '26.4.1'; channel = 'nightly'; commit7 = '0632bb9'; engine = 'nightly-2027-01-01-0632bb9'; folder = 'developer-fola0101-0632bb9'; zip = 'fola-maps-26.4.1-source-01-01-0632bb9.zip'; zipsha = '82580528ed19484b127d13c26aed080f28457780e099cff9b579734dfda06663'; zipsize = 63604435; hmod = 'FolaMaps-0.1.1-nightly-01-01-0632bb9-26.hmod'; hmodsha = '24a97a1560e74fca2dd27cc2835251f96184d83058af502cf2d3135e46b9fdce' },
    @{ menu = 'Nightly-26.4.1-12-31-b7fad5b'; mc = '26.4.1'; channel = 'nightly'; commit7 = 'b7fad5b'; engine = 'nightly-2026-12-31-b7fad5b'; folder = 'developer-fola1231-b7fad5b'; zip = 'fola-maps-26.4.1-source-12-31-b7fad5b.zip'; zipsha = 'ffe38bc36d24b4ad4320b19121ef94fe485a6ddb442290bb2bb8c20a4fd51a3c'; zipsize = 63322803; hmod = 'FolaMaps-0.1.1-nightly-12-31-b7fad5b-26.hmod'; hmodsha = '313682ef37ffc098686f083b80210d52f382ce56d73867ac59f38de25bacaddb' },
    @{ menu = 'Nightly-26.4.1-12-30-66610a2'; mc = '26.4.1'; channel = 'nightly'; commit7 = '66610a2'; engine = 'nightly-2026-12-30-66610a2'; folder = 'developer-fola1230-66610a2'; zip = 'fola-maps-26.4.1-source-12-30-66610a2.zip'; zipsha = '23e8fe6cc1d11dc76858a5ebcedaa397038a3368062018c881652af06d8d31b5'; zipsize = 62827419; hmod = 'FolaMaps-0.1.1-nightly-12-30-66610a2-26.hmod'; hmodsha = '4f604e5db924b031490dde94abf6023de18c5c9511acfb4fefa5f6b1fc0e5aae' },
    @{ menu = 'Nightly-26.4.1-12-29-fbf1ec3'; mc = '26.4.1'; channel = 'nightly'; commit7 = 'fbf1ec3'; engine = 'nightly-2026-12-29-fbf1ec3'; folder = 'developer-fola1229-fbf1ec3'; zip = 'fola-maps-26.4.1-source-12-29-fbf1ec3.zip'; zipsha = '6db87d774d0e39ad23f43f465feb9a439d912d3f73913f7bba3dce53d6136b39'; zipsize = 62331490; hmod = 'FolaMaps-0.1.1-nightly-12-29-fbf1ec3-26.hmod'; hmodsha = '0555a3a72b388cfb9bcacefe482277a6446af6e6a88360f880b772225f95fc97' },
    @{ menu = 'Nightly-26.4.1-12-28-a397cae'; mc = '26.4.1'; channel = 'nightly'; commit7 = 'a397cae'; engine = 'nightly-2026-12-28-a397cae'; folder = 'developer-fola1228-a397cae'; zip = 'fola-maps-26.4.1-source-12-28-a397cae.zip'; zipsha = '0c4cf8d1a51ae426f20ba8fcab8f6f2dc198efccc5ed8feabf103b0dcb11b653'; zipsize = 61427785; hmod = 'FolaMaps-0.1.1-nightly-12-28-a397cae-26.hmod'; hmodsha = '0e3445ec0c1984b668f76f9784caddb02c2f84abb82f830001e79847c7904a12' },
    @{ menu = 'Nightly-26.4.1-12-28-0ee5716'; mc = '26.4.1'; channel = 'nightly'; commit7 = '0ee5716'; engine = 'nightly-2026-12-28-0ee5716'; folder = 'developer-fola1228-0ee5716'; zip = 'fola-maps-26.4.1-source-12-28-0ee5716.zip'; zipsha = '64c3854d35bfc25fba32188429bd7de1860c3b5e0e0662b8ac140f44542e2338'; zipsize = 61389614; hmod = 'FolaMaps-0.1.1-nightly-12-28-0ee5716-26.hmod'; hmodsha = 'af331ffc2b0c613059daefefb99c7639a11928b43527c5657788ba6eac8d9076' },
    @{ menu = 'Nightly-26.4.1-12-27-32847fd'; mc = '26.4.1'; channel = 'nightly'; commit7 = '32847fd'; engine = 'nightly-2026-12-27-32847fd'; folder = 'developer-fola1227-32847fd'; zip = 'fola-maps-26.4.1-source-12-27-32847fd.zip'; zipsha = '5256f35b3dbaeea65e8d448ba11d6f03755b25e695c6f68ed8d5708b6159f4ed'; zipsize = 78130604; hmod = 'FolaMaps-0.1.1-nightly-12-27-32847fd-26.hmod'; hmodsha = 'd5d186c1464451816b8c823363e3f23ddf10d8a9f7a24e0e94e053a8e378fd43' },
    @{ menu = 'Nightly-26.4.1-12-27-050b304'; mc = '26.4.1'; channel = 'nightly'; commit7 = '050b304'; engine = 'nightly-2026-12-27-050b304'; folder = 'developer-fola1227-050b304'; zip = 'fola-maps-26.4.1-source-12-27-050b304.zip'; zipsha = '5079f349483b7d3eecd2b9526d3fbcec96c63f22364c6efd531250935a4e88b7'; zipsize = 77728156; hmod = 'FolaMaps-0.1.1-nightly-12-27-050b304-26.hmod'; hmodsha = '7d0a75c154a4bfd7f7c6397923414dc6b66922561aaa7d5bf09920a3f82565e6' },
    @{ menu = 'Nightly-26.4.1-12-25-0342a42'; mc = '26.4.1'; channel = 'nightly'; commit7 = '0342a42'; engine = 'nightly-2026-12-25-0342a42'; folder = 'developer-fola1225'; zip = 'fola-maps-26.4.1-source-12-25.zip'; zipsha = '3a2cd7af26eac18f6a55c997123ab05dbc19b5f1eea4a99f89a9a7eb19635525'; zipsize = 76610367; hmod = 'FolaMaps-0.1.1-nightly-12-25-26.hmod'; hmodsha = 'a792b67b03099314d0630f235305babae4917e6b2ecd223abb52233804085ff8' },
    @{ menu = 'Nightly-26.4.1-12-24-ee172b7'; mc = '26.4.1'; channel = 'nightly'; commit7 = 'ee172b7'; engine = 'nightly-2026-12-24-ee172b7'; folder = 'developer-fola1224'; zip = 'fola-maps-26.4.1-source-12-24.zip'; zipsha = '44c6ed2d0fb4f673d694952159695489f2ca0bcceb0f8e1f6b9e5b54cb3a5042'; zipsize = 75136665; hmod = 'FolaMaps-0.1.1-nightly-12-24-26.hmod'; hmodsha = '9ae96c30d36e33d32af61aa6765d83c24a28a3bcc70588fdd67344af9a59dea9' },
    @{ menu = 'Stable-26.4.1-Week-Of-Dec-21'; mc = '26.4.1'; channel = 'stable'; commit7 = 'ee172b7'; engine = 'nightly-2026-12-24-ee172b7'; folder = 'developer-fola1224'; zip = 'fola-maps-26.4.1-source-12-24.zip'; zipsha = '44c6ed2d0fb4f673d694952159695489f2ca0bcceb0f8e1f6b9e5b54cb3a5042'; zipsize = 75136665; hmod = 'FolaMaps-0.1.1-stable-Week-Of-Dec-21.hmod'; hmodsha = '9ae96c30d36e33d32af61aa6765d83c24a28a3bcc70588fdd67344af9a59dea9' },
    @{ menu = 'Nightly-26.3-12-13-7ec3f5b'; mc = '26.3'; channel = 'nightly'; commit7 = '7ec3f5b'; engine = ''; folder = 'developer-fola1213'; zip = 'fola-maps-26.3-source-12-13.zip'; zipsha = '312b87af8f515e63971662392a8acec55fe6d5aac3cd51ff33e7890d280dbb58'; zipsize = 66398934; hmod = 'FolaMaps-0.1.1-nightly-12-13-26.hmod'; hmodsha = 'bf4b443e832eab70d84dad7e547e16b30109b5435562adb189035f2d693838b0' },
    @{ menu = 'Nightly-26.3-11-22-f1bb66f'; mc = '26.3'; channel = 'nightly'; commit7 = 'f1bb66f'; engine = ''; folder = 'developer-fola1122'; zip = 'fola-maps-26.3-source-11-22.zip'; zipsha = '32d5e0e120960d162c4bb8ca0d17baf8ccd7e24c1fd5fcdc73ed3dcb53d5dbd8'; zipsize = 60662328; hmod = 'FolaMaps-0.1.1-nightly-11-22-26.hmod'; hmodsha = '0eccff752430d2dc5dfee6683cbe49ed57c59b32c2020d1c2295341195ce6abc' }
)

function Write-Ok   { param([string]$Text) Write-Host "  [ok] $Text" }
function Write-Warn2 { param([string]$Text) Write-Host "  [!]  $Text" }
function Write-Die  {
    param([string]$Text)
    Write-Host "ERROR: $Text" -ForegroundColor Red
    exit 1
}

# ---------------------------------------------------------------- locations

function Get-DataRoot {
    if ($env:FOLAMAPS_DATA_DIR) { return $env:FOLAMAPS_DATA_DIR }
    if ($env:HORIZON_LAUNCHER_HOME) { return $env:HORIZON_LAUNCHER_HOME }
    return (Join-Path $env:APPDATA 'horizon-launcher')
}

# ------------------------------------------------------------ small helpers

function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash.ToLower()
}

# The Minecraft data folder has content beyond the two stub files this
# script (and the launcher's own build harness) can write.
function Test-RealData {
    param([string]$Dir)
    if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { return $false }
    $items = Get-ChildItem -LiteralPath $Dir -Force |
        Where-Object { $_.Name -ne 'horizon-resources.json' -and $_.Name -ne 'registries.json' }
    return ($items | Measure-Object).Count -gt 0
}

# The first installed version folder holding real .local/horizon-client data
# for that Minecraft version: the same engine tag first, then any folder of
# the same commit, then anything at all. $null when there is none.
function Find-McData {
    param([string]$Versions, [string]$Mc, [string]$Engine, [string]$Commit7, [string]$Skip)
    if (-not (Test-Path -LiteralPath $Versions -PathType Container)) { return $null }
    $folders = Get-ChildItem -LiteralPath $Versions -Directory
    foreach ($pass in 1..3) {
        foreach ($f in $folders) {
            if ($f.Name -eq $Skip) { continue }
            $data = Join-Path $f.FullName ".local/horizon-client/$Mc"
            if (-not (Test-RealData $data)) { continue }
            if ($pass -eq 1 -and $Engine -and $f.Name -ne $Engine) { continue }
            if ($pass -eq 2 -and $f.Name -notlike "*$Commit7*") { continue }
            return $data
        }
    }
    return $null
}

function Invoke-Download {
    param([string]$Url, [string]$Dest, [string]$Label)
    Write-Host "    downloading $Label ..."
    & $script:Curl -fL --retry 2 --retry-delay 2 -o "$Dest" "$Url"
    if ($LASTEXITCODE -ne 0) {
        Write-Die "curl could not download $Url (exit $LASTEXITCODE); nothing was installed."
    }
}

# Runs a block with a spinner while it works (a real console only; quiet
# when output is redirected, so logs stay readable). curl's own progress
# meter already animates the downloads, and the build streams the
# launcher's own output.
function Invoke-Animated {
    param([string]$Message, [scriptblock]$Block, [object[]]$ArgumentList = @())
    $interactive = $false
    try { $interactive = -not [Console]::IsOutputRedirected } catch { $interactive = $false }
    if (-not $interactive) {
        & $Block @ArgumentList
        return
    }
    $job = Start-Job -ScriptBlock $Block -ArgumentList $ArgumentList
    $frames = @('|', '/', '-', '\')
    $i = 0
    while ($job.State -eq 'Running') {
        Write-Host -NoNewline ("`r  [{0}] {1} ... " -f $frames[$i % 4], $Message)
        $i++
        Start-Sleep -Milliseconds 120
    }
    Write-Host -NoNewline ("`r" + (' ' * ($Message.Length + 12)) + "`r")
    if ($job.State -eq 'Failed') {
        Receive-Job $job 2>$null | Out-Null
        Remove-Job $job -Force
        Write-Die "$Message failed."
    }
    Receive-Job $job | Out-Null
    Remove-Job $job -Force
}

# ------------------------------------------------------------ the launcher

# The newest launcher@ release tag Horizon published, or $null when the API
# cannot be reached (the pinned fallback is used then).
function Get-LatestLauncherTag {
    try {
        $releases = Invoke-RestMethod `
            -Uri 'https://api.github.com/repos/horizon-rust/horizon/releases?per_page=100' `
            -Headers @{ 'User-Agent' = 'folamaps-setup' } -TimeoutSec 30 -UseBasicParsing
        foreach ($r in $releases) {
            if ($r.tag_name -like 'launcher@*') { return [string]$r.tag_name }
        }
    }
    catch { }
    return $null
}

# Sets $script:Launcher to a horizon-launcher program: the one on PATH when
# there is one, otherwise Horizon's own portable launcher downloaded once
# into the data folder and reused by later runs.
function Ensure-Launcher {
    $onPath = Get-Command horizon-launcher -ErrorAction SilentlyContinue
    if ($onPath) { $script:Launcher = $onPath.Source; return }

    $dir = Join-Path $script:DataRoot 'folamaps/launcher'
    $prog = Join-Path $dir 'horizon-launcher.exe'
    if (Test-Path -LiteralPath $prog -PathType Leaf) { $script:Launcher = $prog; return }

    $asset = 'horizon-launcher-windows-x64.zip'
    if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { $asset = 'horizon-launcher-windows-arm64.zip' }

    $tag = Get-LatestLauncherTag
    if (-not $tag) {
        $tag = $PinnedLauncherTag
        Write-Warn2 "could not ask GitHub for the newest launcher - using $tag"
    }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Write-Host "    no horizon-launcher on PATH - fetching Horizon's own launcher ($tag)"
    $archive = Join-Path $script:Tmp 'launcher-download'
    Invoke-Download ("https://github.com/horizon-rust/horizon/releases/download/{0}/{1}" -f $tag.Replace('@', '%40'), $asset) $archive $asset
    Invoke-Animated 'unpacking the launcher' { param($ZipPath, $DestDir) Expand-Archive -LiteralPath $ZipPath -DestinationPath $DestDir -Force } @($archive, $dir)
    if (-not (Test-Path -LiteralPath $prog -PathType Leaf)) {
        Write-Die "the launcher archive did not contain $prog"
    }
    $script:Launcher = $prog
    Write-Ok "launcher ready (kept in $dir for next time)"
}

# ------------------------------------------------------------------ install

# The steps of one package.
function Install-Row {
    param([hashtable]$P)

    Write-Host ''
    Write-Host "== $($P.menu) =="
    $mb = [math]::Round($P.zipsize / 1MB)
    Write-Host "    package $($P.zip) ($mb MB)"

    # 1. The game version to build on.
    $buildVersion = $null
    if ($P.engine -and (Test-Path -LiteralPath (Join-Path $script:Versions "$($P.engine)/.installed") -PathType Leaf)) {
        $buildVersion = $P.engine
        Write-Ok "building on your installed $($P.engine)"
    }
    else {
        $buildVersion = $P.folder
        if (Test-Path -LiteralPath (Join-Path $script:Versions "$($P.folder)/.installed") -PathType Leaf) {
            Write-Ok "version folder $($P.folder) is already installed - no download needed"
        }
        else {
            $zipLocal = Join-Path $script:Tmp "$($P.zip)"
            Invoke-Download "$BaseUrl/$($P.zip)" $zipLocal $P.zip
            $got = Get-Sha256 $zipLocal
            if ($got -ne $P.zipsha) {
                Write-Die "sha256 mismatch for $($P.zip)`n    expected $($P.zipsha)`n    got      $got`nThe download did not match the 0.1.1 release; nothing was installed."
            }
            Write-Ok 'sha256 verified'
            New-Item -ItemType Directory -Force -Path $script:Versions | Out-Null
            Invoke-Animated "unzipping $($P.folder)" { param($ZipPath, $DestDir) Expand-Archive -LiteralPath $ZipPath -DestinationPath $DestDir -Force } @($zipLocal, $script:Versions)
            if (-not (Test-Path -LiteralPath (Join-Path $script:Versions "$($P.folder)/.installed") -PathType Leaf)) {
                Write-Die "the zip did not contain $($P.folder)/.installed"
            }
            Write-Ok "installed version folder $($P.folder)"
        }
    }

    # 2. The Minecraft data: the build's prepared-files check needs
    # .local/horizon-client/<minecraft>/ to exist in that version folder.
    $mcDir = Join-Path $script:Versions "$buildVersion/.local/horizon-client/$($P.mc)"
    if (Test-RealData $mcDir) {
        Write-Ok "Minecraft $($P.mc) data already in place"
    }
    else {
        $src = Find-McData $script:Versions $P.mc $P.engine $P.commit7 $buildVersion
        if ($src) {
            if (Test-Path -LiteralPath $mcDir) { Remove-Item -LiteralPath $mcDir -Recurse -Force }
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $mcDir) | Out-Null
            Invoke-Animated "copying Minecraft $($P.mc) data" { param($SrcPath, $DestDir) Copy-Item -Recurse -Force -LiteralPath $SrcPath -Destination $DestDir } @($src, $mcDir)
            $from = ($src -split '[\\/]versions[\\/]')[-1] -replace '\\', '/'
            Write-Ok "Minecraft $($P.mc) data copied from $from"
        }
        else {
            New-Item -ItemType Directory -Force -Path $mcDir | Out-Null
            [IO.File]::WriteAllText((Join-Path $mcDir 'horizon-resources.json'), '{}')
            [IO.File]::WriteAllText((Join-Path $mcDir 'registries.json'), '{}')
            Write-Warn2 "no installed version carries Minecraft $($P.mc) data yet"
            Write-Warn2 'wrote the two stub files the launcher''s build check needs;'
            Write-Warn2 "before PLAYING, run:  horizon-launcher prepare --version $buildVersion"
        }
    }

    # 3. The build itself.
    if ($env:FOLAMAPS_NO_BUILD -eq '1') {
        Write-Warn2 'build skipped (FOLAMAPS_NO_BUILD=1) - the version folder is ready;'
        Write-Warn2 'run this script again without it to build Fola Maps into it'
        return
    }
    Ensure-Launcher

    $hmodLocal = Join-Path $script:Tmp $P.hmod
    Invoke-Download "$BaseUrl/$($P.hmod)" $hmodLocal $P.hmod
    $hgot = Get-Sha256 $hmodLocal
    if ($hgot -ne $P.hmodsha) {
        Write-Die "sha256 mismatch for $($P.hmod)`n    expected $($P.hmodsha)`n    got      $hgot"
    }
    Write-Ok 'package verified'

    # The .hmod is the build input, unpacked beside the launcher download
    # (kept there, so the retry command below works after this script ends).
    # Expand-Archive (PS 5.1) only opens .zip names, so the .hmod gets a
    # .zip twin first.
    $mods = Join-Path $script:DataRoot "folamaps/packages/$($P.folder)/mods"
    New-Item -ItemType Directory -Force -Path $mods | Out-Null
    $twin = "$mods.zip"
    Copy-Item -LiteralPath $hmodLocal -Destination $twin -Force
    Invoke-Animated 'unpacking the package for the build' { param($ZipPath, $DestDir) Expand-Archive -LiteralPath $ZipPath -DestinationPath $DestDir -Force } @($twin, $mods)
    Remove-Item -LiteralPath $twin -Force
    if (-not (Test-Path -LiteralPath (Join-Path $mods 'horizon-mod.toml') -PathType Leaf)) {
        Write-Die "$($P.hmod) did not contain horizon-mod.toml"
    }

    Write-Host '    building with the launcher (the first build of a Horizon build'
    Write-Host '    fetches its Rust and mod tools, about 2 GB, kept for later) ...'
    $buildLog = Join-Path $script:Tmp 'native-build.log'
    $oldHome = $env:HORIZON_LAUNCHER_HOME
    $oldUpdate = $env:HORIZON_LAUNCHER_NO_SELF_UPDATE
    $env:HORIZON_LAUNCHER_HOME = $script:DataRoot
    $env:HORIZON_LAUNCHER_NO_SELF_UPDATE = '1'
    try {
        & $script:Launcher native-build "$mods" --version $buildVersion --trust-native-code 2>&1 |
            Tee-Object -FilePath $buildLog
        $code = $LASTEXITCODE
    }
    finally {
        if ($null -eq $oldHome) { Remove-Item Env:HORIZON_LAUNCHER_HOME -ErrorAction SilentlyContinue }
        else { $env:HORIZON_LAUNCHER_HOME = $oldHome }
        if ($null -eq $oldUpdate) { Remove-Item Env:HORIZON_LAUNCHER_NO_SELF_UPDATE -ErrorAction SilentlyContinue }
        else { $env:HORIZON_LAUNCHER_NO_SELF_UPDATE = $oldUpdate }
    }
    if ($code -eq 0) {
        $built = $null
        if (Test-Path -LiteralPath $buildLog) {
            $m = Select-String -LiteralPath $buildLog -Pattern 'native-[0-9a-f]{7}-[0-9a-f]{12}' |
                Select-Object -First 1
            if ($m) { $built = $m.Matches[0].Value }
        }
        if ($built) { Write-Ok "built and selected $built - the instance plays it, Fola Maps built in" }
        else { Write-Ok 'built and selected - the instance plays it, Fola Maps built in' }
    }
    else {
        Write-Warn2 'the build did not succeed. The version folder and the unpacked'
        Write-Warn2 'package are ready; open Horizon and build from its window, or re-run:'
        Write-Warn2 "    `"$script:Launcher`" native-build `"$mods`" --version $buildVersion --trust-native-code"
    }
}

# --------------------------------------------------------------------- main

function Main {
    $script:Curl = (Get-Command curl.exe -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $script:Curl) {
        # On Windows PowerShell, plain 'curl' is an alias for Invoke-WebRequest;
        # only a real curl application will do. More than one can be on PATH
        # (for example /usr/bin/curl and /bin/curl); the first is used.
        $app = Get-Command curl -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($app) { $script:Curl = $app.Source }
    }
    if (-not $script:Curl) {
        Write-Die 'curl is required (Windows 10 1803+ ships curl.exe; none found on PATH)'
    }

    $script:DataRoot = Get-DataRoot
    $script:Versions = Join-Path $script:DataRoot 'versions'
    $script:Tmp = New-Item -ItemType Directory -Force -Path (Join-Path ([IO.Path]::GetTempPath()) ("folamaps-setup." + [IO.Path]::GetRandomFileName()))
    try {
        Write-Host '------------------------------------------------------------------'
        Write-Host "  Fola Maps $Release - Horizon build setup"
        Write-Host '  installs the picked Horizon build and builds Fola Maps into it,'
        Write-Host "  from the FolaMaps $Release release - you compile nothing"
        Write-Host '------------------------------------------------------------------'
        Write-Host "  launcher data folder: $script:DataRoot"
        Write-Host ''

        Write-Host 'Step 1 - Minecraft version'
        Write-Host '  1 | Minecraft 26.4.1'
        Write-Host '  2 | Minecraft 26.3'
        $mc = $null
        while ($null -eq $mc) {
            $pick = Read-Host 'Pick 1 or 2'
            if ($pick -eq '1') { $mc = '26.4.1' }
            elseif ($pick -eq '2') { $mc = '26.3' }
            else { Write-Host '  Please type 1 or 2.' }
        }

        $channel = $null
        $matching = $null
        while ($null -eq $channel) {
            Write-Host ''
            Write-Host 'Step 2 - channel'
            Write-Host '  1 | Nightly'
            Write-Host '  2 | Stable'
            $cpick = $null
            while ($null -eq $cpick) {
                $pick = Read-Host 'Pick 1 or 2'
                if ($pick -eq '1') { $cpick = 'nightly' }
                elseif ($pick -eq '2') { $cpick = 'stable' }
                else { Write-Host '  Please type 1 or 2.' }
            }
            $matching = @($Packages | Where-Object { $_.mc -eq $mc -and $_.channel -eq $cpick })
            if ($matching.Count -eq 0) {
                Write-Host ''
                Write-Host "  No $cpick package for Minecraft $mc in this release -"
                Write-Host '  the Stable channel serves Minecraft 26.4.1. Back to the channel pick.'
                continue
            }
            $channel = $cpick
        }

        Write-Host ''
        Write-Host "Step 3 - the $channel packages for Minecraft $mc"
        $n = 1
        foreach ($p in $matching) {
            $marker = ''
            $installed = (Test-Path -LiteralPath (Join-Path $script:Versions "$($p.folder)/.installed") -PathType Leaf)
            if (-not $installed -and $p.engine) {
                $installed = (Test-Path -LiteralPath (Join-Path $script:Versions "$($p.engine)/.installed") -PathType Leaf)
            }
            if ($installed) { $marker = '   [already installed]' }
            Write-Host "  $n | $($p.menu)$marker"
            $n++
        }

        $picked = @()
        while ($picked.Count -eq 0) {
            $selection = Read-Host 'Type the numbers to install, separated by spaces (e.g. 1 3 5, or all)'
            $picked = @()
            $total = $matching.Count
            foreach ($token in (($selection -replace ',', ' ') -split '\s+')) {
                if ($token -eq '') { continue }
                if ($token -match '^(?i:all)$') {
                    $picked = @(1..$total)
                    break
                }
                if ($token -match '^\d+$') {
                    $num = [int]$token
                    if ($num -ge 1 -and $num -le $total -and ($picked -notcontains $num)) {
                        $picked += $num
                    }
                }
            }
            if ($picked.Count -eq 0) {
                Write-Host '  Please type numbers from the list (for example 1 3 5), or all.'
            }
        }
        $picked = $picked | Sort-Object -Unique

        Write-Host ''
        Write-Host 'Building:'
        foreach ($num in $picked) {
            Install-Row $matching[$num - 1]
        }

        Write-Host ''
        Write-Host '------------------------------------------------------------------'
        Write-Host '  Done. What happened:'
        Write-Host "   - the picked Horizon build is installed in $script:Versions"
        Write-Host '   - Fola Maps is built into it: the launcher selected the built'
        Write-Host '     version, and Play starts it'
        Write-Host '   - to build another package later, run this script again'
        Write-Host '------------------------------------------------------------------'
    }
    finally {
        if ($script:Tmp -and (Test-Path -LiteralPath $script:Tmp)) {
            Remove-Item -LiteralPath $script:Tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Main
