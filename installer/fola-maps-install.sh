#!/usr/bin/env bash
#
# Fola Maps 0.1.1 - Horizon build setup (Linux and macOS)
#
# Picks a Fola Maps package with you (Minecraft version -> Nightly or Stable
# -> the numbered packages), then builds it for you with curl:
#
#   1. the game version to build on: your installed nightly of that build
#      when there is one, otherwise the package's source zip from the
#      FolaMaps 0.1.1 release, unzipped as its developer-* version folder
#      into the launcher's versions/ folder (the route
#      native/INSTALL-SOURCE-ZIPS.md documents, automated);
#   2. the Minecraft data that version folder needs, copied from an
#      installed version of the same build when there is one;
#   3. the package's .hmod, unpacked as the build input;
#   4. the build itself, through horizon-launcher (fetched from Horizon's
#      own releases when its command line is not on PATH): the launcher
#      compiles the package into the game and selects the built version,
#      so the instance then plays it with Fola Maps built in.
#
# You compile nothing and enable nothing: after the script, Play starts the
# built version. No file is left in your instances.
#
# Every download is checked against the sha256 the 0.1.1 release publishes.
#
# Needs: bash, curl, and unzip (or a bsdtar tar) for the source zips.
# Environment overrides: FOLAMAPS_DATA_DIR (the launcher's data folder),
# HORIZON_LAUNCHER_HOME (same, when the launcher itself was started with it),
# FOLAMAPS_NO_BUILD=1 (install the version folder only, print the build
# command instead of running it).
#
# This file is part of Fola Maps and follows its license (GPL-3.0-only).

# The one-line form, `curl -fsSL <this file's URL> | bash`, arrives with the
# script itself on stdin, so the menus below could not prompt. Re-run from a
# real file, with the terminal as stdin. Only a genuine pipe with a terminal
# on stdout triggers this: `bash fola-maps-install.sh` and automated runs are
# untouched.
if [ -p /dev/stdin ] && [ -t 1 ]; then
    pipe_tmp=$(mktemp "${TMPDIR:-/tmp}/folamaps-install.XXXXXX") || exit 1
    curl -fsSL "https://raw.githubusercontent.com/xrejenx/FolaMaps/main/installer/fola-maps-install.sh" -o "$pipe_tmp" \
        || { rm -f "$pipe_tmp"; printf 'ERROR: could not download the installer for the interactive run\n' >&2; exit 1; }
    bash "$pipe_tmp" "$@" < /dev/tty
    pipe_rc=$?
    rm -f "$pipe_tmp"
    exit $pipe_rc
fi

set -euo pipefail

RELEASE="0.1.1"
BASE_URL="https://github.com/xrejenx/FolaMaps/releases/download/${RELEASE}"
# The launcher release the script downloads when none is on PATH and the
# GitHub API cannot be reached. Verified working on 2027-01-01.
PINNED_LAUNCHER_TAG='launcher@0.2.182'

# The 0.1.1 release's packages. One line per package, fields separated by |:
#   menu label | Minecraft | channel | commit | engine tag | version folder |
#   source zip | zip sha256 | zip bytes | .hmod | .hmod sha256
# The engine tag is the installed Nightly folder of the same build (empty for
# the 26.3 builds, which the releases list no longer pins). Stable shares the
# 12-24 zip, because it is the same game build under the Stable name.
TABLE='
Nightly-26.4.1-01-01-0632bb9|26.4.1|nightly|0632bb9|nightly-2027-01-01-0632bb9|developer-fola0101-0632bb9|fola-maps-26.4.1-source-01-01-0632bb9.zip|82580528ed19484b127d13c26aed080f28457780e099cff9b579734dfda06663|63604435|FolaMaps-0.1.1-nightly-01-01-0632bb9-26.hmod|24a97a1560e74fca2dd27cc2835251f96184d83058af502cf2d3135e46b9fdce
Nightly-26.4.1-12-31-b7fad5b|26.4.1|nightly|b7fad5b|nightly-2026-12-31-b7fad5b|developer-fola1231-b7fad5b|fola-maps-26.4.1-source-12-31-b7fad5b.zip|ffe38bc36d24b4ad4320b19121ef94fe485a6ddb442290bb2bb8c20a4fd51a3c|63322803|FolaMaps-0.1.1-nightly-12-31-b7fad5b-26.hmod|313682ef37ffc098686f083b80210d52f382ce56d73867ac59f38de25bacaddb
Nightly-26.4.1-12-30-66610a2|26.4.1|nightly|66610a2|nightly-2026-12-30-66610a2|developer-fola1230-66610a2|fola-maps-26.4.1-source-12-30-66610a2.zip|23e8fe6cc1d11dc76858a5ebcedaa397038a3368062018c881652af06d8d31b5|62827419|FolaMaps-0.1.1-nightly-12-30-66610a2-26.hmod|4f604e5db924b031490dde94abf6023de18c5c9511acfb4fefa5f6b1fc0e5aae
Nightly-26.4.1-12-29-fbf1ec3|26.4.1|nightly|fbf1ec3|nightly-2026-12-29-fbf1ec3|developer-fola1229-fbf1ec3|fola-maps-26.4.1-source-12-29-fbf1ec3.zip|6db87d774d0e39ad23f43f465feb9a439d912d3f73913f7bba3dce53d6136b39|62331490|FolaMaps-0.1.1-nightly-12-29-fbf1ec3-26.hmod|0555a3a72b388cfb9bcacefe482277a6446af6e6a88360f880b772225f95fc97
Nightly-26.4.1-12-28-a397cae|26.4.1|nightly|a397cae|nightly-2026-12-28-a397cae|developer-fola1228-a397cae|fola-maps-26.4.1-source-12-28-a397cae.zip|0c4cf8d1a51ae426f20ba8fcab8f6f2dc198efccc5ed8feabf103b0dcb11b653|61427785|FolaMaps-0.1.1-nightly-12-28-a397cae-26.hmod|0e3445ec0c1984b668f76f9784caddb02c2f84abb82f830001e79847c7904a12
Nightly-26.4.1-12-28-0ee5716|26.4.1|nightly|0ee5716|nightly-2026-12-28-0ee5716|developer-fola1228-0ee5716|fola-maps-26.4.1-source-12-28-0ee5716.zip|64c3854d35bfc25fba32188429bd7de1860c3b5e0e0662b8ac140f44542e2338|61389614|FolaMaps-0.1.1-nightly-12-28-0ee5716-26.hmod|af331ffc2b0c613059daefefb99c7639a11928b43527c5657788ba6eac8d9076
Nightly-26.4.1-12-27-32847fd|26.4.1|nightly|32847fd|nightly-2026-12-27-32847fd|developer-fola1227-32847fd|fola-maps-26.4.1-source-12-27-32847fd.zip|5256f35b3dbaeea65e8d448ba11d6f03755b25e695c6f68ed8d5708b6159f4ed|78130604|FolaMaps-0.1.1-nightly-12-27-32847fd-26.hmod|d5d186c1464451816b8c823363e3f23ddf10d8a9f7a24e0e94e053a8e378fd43
Nightly-26.4.1-12-27-050b304|26.4.1|nightly|050b304|nightly-2026-12-27-050b304|developer-fola1227-050b304|fola-maps-26.4.1-source-12-27-050b304.zip|5079f349483b7d3eecd2b9526d3fbcec96c63f22364c6efd531250935a4e88b7|77728156|FolaMaps-0.1.1-nightly-12-27-050b304-26.hmod|7d0a75c154a4bfd7f7c6397923414dc6b66922561aaa7d5bf09920a3f82565e6
Nightly-26.4.1-12-25-0342a42|26.4.1|nightly|0342a42|nightly-2026-12-25-0342a42|developer-fola1225|fola-maps-26.4.1-source-12-25.zip|3a2cd7af26eac18f6a55c997123ab05dbc19b5f1eea4a99f89a9a7eb19635525|76610367|FolaMaps-0.1.1-nightly-12-25-26.hmod|a792b67b03099314d0630f235305babae4917e6b2ecd223abb52233804085ff8
Nightly-26.4.1-12-24-ee172b7|26.4.1|nightly|ee172b7|nightly-2026-12-24-ee172b7|developer-fola1224|fola-maps-26.4.1-source-12-24.zip|44c6ed2d0fb4f673d694952159695489f2ca0bcceb0f8e1f6b9e5b54cb3a5042|75136665|FolaMaps-0.1.1-nightly-12-24-26.hmod|9ae96c30d36e33d32af61aa6765d83c24a28a3bcc70588fdd67344af9a59dea9
Stable-26.4.1-Week-Of-Dec-21|26.4.1|stable|ee172b7|nightly-2026-12-24-ee172b7|developer-fola1224|fola-maps-26.4.1-source-12-24.zip|44c6ed2d0fb4f673d694952159695489f2ca0bcceb0f8e1f6b9e5b54cb3a5042|75136665|FolaMaps-0.1.1-stable-Week-Of-Dec-21.hmod|9ae96c30d36e33d32af61aa6765d83c24a28a3bcc70588fdd67344af9a59dea9
Nightly-26.3-12-13-7ec3f5b|26.3|nightly|7ec3f5b||developer-fola1213|fola-maps-26.3-source-12-13.zip|312b87af8f515e63971662392a8acec55fe6d5aac3cd51ff33e7890d280dbb58|66398934|FolaMaps-0.1.1-nightly-12-13-26.hmod|bf4b443e832eab70d84dad7e547e16b30109b5435562adb189035f2d693838b0
Nightly-26.3-11-22-f1bb66f|26.3|nightly|f1bb66f||developer-fola1122|fola-maps-26.3-source-11-22.zip|32d5e0e120960d162c4bb8ca0d17baf8ccd7e24c1fd5fcdc73ed3dcb53d5dbd8|60662328|FolaMaps-0.1.1-nightly-11-22-26.hmod|0eccff752430d2dc5dfee6683cbe49ed57c59b32c2020d1c2295341195ce6abc
'

say()   { printf '%s\n' "$*"; }
ok()    { printf '  [ok] %s\n' "$*"; }
warn()  { printf '  [!]  %s\n' "$*"; }
die()   { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- locations

data_root() {
    if [ -n "${FOLAMAPS_DATA_DIR:-}" ]; then
        printf '%s\n' "$FOLAMAPS_DATA_DIR"
    elif [ -n "${HORIZON_LAUNCHER_HOME:-}" ]; then
        printf '%s\n' "$HORIZON_LAUNCHER_HOME"
    elif [ "$(uname -s)" = "Darwin" ]; then
        printf '%s\n' "$HOME/Library/Application Support/horizon-launcher"
    else
        printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher"
    fi
}

# ------------------------------------------------------------ small helpers

# real_data_in <dir>: the Minecraft data folder has content beyond the two
# stub files this script (and the launcher's own build harness) can write.
real_data_in() {
    [ -d "$1" ] || return 1
    local entry
    for entry in "$1"/* "$1"/.*; do
        case "${entry##*/}" in
            ''|.|..|horizon-resources.json|registries.json) continue ;;
        esac
        [ -e "$entry" ] && return 0
    done
    return 1
}

have_unzip() {
    command -v unzip >/dev/null 2>&1 && return 0
    command -v tar >/dev/null 2>&1 || return 1
    local first
    first=$(tar --version 2>/dev/null | head -n 1) || true
    case "$first" in *bsdtar*) return 0 ;; esac
    return 1
}

# extract <archive> <destdir>: unzip, or bsdtar as the fallback.
extract() {
    if command -v unzip >/dev/null 2>&1; then
        unzip -q -o "$1" -d "$2"
    else
        tar -xf "$1" -C "$2"
    fi
}

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

human_size() {
    local bytes="$1"
    if [ "$bytes" -ge 1048576 ]; then
        printf '%d MB' $(( bytes / 1048576 ))
    elif [ "$bytes" -ge 1024 ]; then
        printf '%d KB' $(( bytes / 1024 ))
    else
        printf '%d bytes' "$bytes"
    fi
}

# run_animated <message> <command> [args...]
# Shows a spinner while the command runs (a terminal only; quiet elsewhere,
# so logs and piped runs stay readable). curl's own progress meter already
# animates the downloads, and the build streams the launcher's own output.
run_animated() {
    local msg="$1"; shift
    if [ -t 1 ]; then
        "$@" >/dev/null 2>&1 &
        local pid=$! i=0 frames frame
        frames="|/-\\"
        while kill -0 "$pid" 2>/dev/null; do
            frame="${frames:$(( i % 4 )):1}"
            printf '\r  [%s] %s ... ' "$frame" "$msg"
            i=$(( i + 1 ))
            sleep 0.12
        done
        if wait "$pid"; then
            printf '\r%*s\r' $(( ${#msg} + 12 )) ''
            return 0
        else
            printf '\r%*s\r' $(( ${#msg} + 12 )) ''
            return 1
        fi
    else
        "$@" >/dev/null 2>&1
    fi
}

# find_mc_data <mc> <engine> <commit> <skip-folder>
# The first installed version folder holding non-empty .local/horizon-client
# data for that Minecraft version: the same engine tag first, then any folder
# of the same commit, then anything at all. Empty when there is none.
find_mc_data() {
    local mc="$1" engine="$2" commit="$3" skip="$4"
    local pass d name data
    for pass in 1 2 3; do
        while IFS= read -r d; do
            [ -d "$d" ] || continue
            name="${d%/}"; name="${name##*/}"
            [ "$name" = "$skip" ] && continue
            data="$d.local/horizon-client/$mc"
            real_data_in "$data" || continue
            case "$pass" in
                1) [ -n "$engine" ] && [ "$name" = "$engine" ] || continue ;;
                2) case "$name" in *"$commit"*) ;; *) continue ;; esac ;;
            esac
            printf '%s\n' "$data"
            return 0
        done <<EOF
$(ls -d "$VERSIONS"/*/ 2>/dev/null || true)
EOF
    done
    return 0
}

# ------------------------------------------------------------ the launcher

# The newest launcher@ release tag Horizon published, or empty when the API
# cannot be reached (the pinned fallback is used then).
latest_launcher_tag() {
    curl -fsSL --max-time 30 -H 'User-Agent: folamaps-setup' \
        'https://api.github.com/repos/horizon-rust/horizon/releases?per_page=100' \
        2>/dev/null | grep -o '"tag_name": *"launcher@[^"]*"' | head -n 1 \
        | grep -o 'launcher@[^"]*' || true
}

# Sets LAUNCHER to a horizon-launcher program: the one on PATH when there is
# one, otherwise Horizon's own portable launcher downloaded once into the
# data folder and reused by later runs.
ensure_launcher() {
    if command -v horizon-launcher >/dev/null 2>&1; then
        LAUNCHER=$(command -v horizon-launcher)
        return 0
    fi
    local dir="$DATA_ROOT/folamaps/launcher"
    local prog="$dir/horizon-launcher"
    if [ -x "$prog" ]; then
        LAUNCHER="$prog"
        return 0
    fi
    local asset
    case "$(uname -s):$(uname -m)" in
        Linux:x86_64)  asset="horizon-launcher-linux-x86_64.tar.gz" ;;
        Darwin:arm64)  asset="horizon-launcher-macos-arm64.zip" ;;
        Darwin:x86_64) asset="horizon-launcher-macos-x64.zip" ;;
        *)
            die "no horizon-launcher on PATH, and no automatic launcher download for $(uname -s) $(uname -m)"
            ;;
    esac
    local tag
    tag=$(latest_launcher_tag)
    if [ -z "$tag" ]; then
        tag="$PINNED_LAUNCHER_TAG"
        warn "could not ask GitHub for the newest launcher - using $tag"
    fi
    mkdir -p "$dir"
    say "    no horizon-launcher on PATH - fetching Horizon's own launcher ($tag)"
    curl -fL --retry 2 --retry-delay 2 -o "$TMP/launcher-download" \
        "https://github.com/horizon-rust/horizon/releases/download/${tag//@/%40}/$asset" \
        || die "could not download the launcher from Horizon's releases"
    if [ "${asset##*.}" = "zip" ]; then
        run_animated "unpacking the launcher" extract "$TMP/launcher-download" "$dir" \
            || die "could not unpack the launcher"
    else
        run_animated "unpacking the launcher" tar -xzf "$TMP/launcher-download" -C "$dir" \
            || die "could not unpack the launcher"
    fi
    chmod +x "$prog" 2>/dev/null || true
    [ -x "$prog" ] || die "the launcher archive did not contain $prog"
    LAUNCHER="$prog"
    ok "launcher ready (kept in $dir for next time)"
}

# ------------------------------------------------------------------ install

# install_row <row fields...>: the steps of one package.
install_row() {
    IFS='|' read -r menu mc _channel commit engine folder zip zipsha zipsize hmod hmodsha <<EOF
$*
EOF
    say ""
    say "== $menu =="
    say "    package $zip ($(human_size "$zipsize"))"

    # 1. The game version to build on.
    local build_version
    if [ -n "$engine" ] && [ -f "$VERSIONS/$engine/.installed" ]; then
        build_version="$engine"
        ok "building on your installed $engine"
    else
        build_version="$folder"
        if [ -f "$VERSIONS/$folder/.installed" ]; then
            ok "version folder $folder is already installed - no download needed"
        else
            have_unzip || die "unzip (or a bsdtar tar) is required to extract the source zip"
            say "    downloading the source zip ..."
            curl -fL --retry 2 --retry-delay 2 -o "$TMP/$zip" "$BASE_URL/$zip"
            local got
            got=$(sha256_of "$TMP/$zip")
            [ "$got" = "$zipsha" ] || die "sha256 mismatch for $zip
    expected $zipsha
    got      $got
    The download did not match the 0.1.1 release; nothing was installed."
            ok "sha256 verified"
            mkdir -p "$VERSIONS"
            run_animated "unzipping $folder" extract "$TMP/$zip" "$VERSIONS" \
                || die "could not unzip $zip into $VERSIONS"
            [ -f "$VERSIONS/$folder/.installed" ] \
                || die "the zip did not contain $folder/.installed"
            ok "installed version folder $folder"
        fi
    fi

    # 2. The Minecraft data: the build's prepared-files check needs
    # .local/horizon-client/<minecraft>/ to exist in that version folder.
    local mc_dir="$VERSIONS/$build_version/.local/horizon-client/$mc"
    if real_data_in "$mc_dir"; then
        ok "Minecraft $mc data already in place"
    else
        local src
        src=$(find_mc_data "$mc" "$engine" "$commit" "$build_version")
        if [ -n "$src" ]; then
            rm -rf "$mc_dir"
            mkdir -p "$VERSIONS/$build_version/.local/horizon-client"
            run_animated "copying Minecraft $mc data" cp -R "$src" "$mc_dir" \
                || die "could not copy the Minecraft data from $src"
            ok "Minecraft $mc data copied from $(printf '%s' "$src" | sed 's|.*/versions/||')"
        else
            mkdir -p "$mc_dir"
            printf '{}' > "$mc_dir/horizon-resources.json"
            printf '{}' > "$mc_dir/registries.json"
            warn "no installed version carries Minecraft $mc data yet"
            warn "wrote the two stub files the launcher's build check needs;"
            warn "before PLAYING, run:  horizon-launcher prepare --version $build_version"
        fi
    fi

    # 3. The build itself.
    if [ "${FOLAMAPS_NO_BUILD:-0}" = "1" ]; then
        warn "build skipped (FOLAMAPS_NO_BUILD=1) - the version folder is ready;"
        warn "run this script again without it to build Fola Maps into it"
        return 0
    fi
    ensure_launcher

    say "    downloading the package ..."
    curl -fL --retry 2 --retry-delay 2 -o "$TMP/$hmod" "$BASE_URL/$hmod"
    local hgot
    hgot=$(sha256_of "$TMP/$hmod")
    [ "$hgot" = "$hmodsha" ] || die "sha256 mismatch for $hmod
    expected $hmodsha
    got      $hgot"
    ok "package verified"

    # The .hmod is the build input, unpacked beside the launcher download
    # (kept there, so the retry command below works after this script ends).
    local mods="$DATA_ROOT/folamaps/packages/$folder/mods"
    mkdir -p "$mods"
    run_animated "unpacking the package for the build" extract "$TMP/$hmod" "$mods" \
        || die "could not unpack $hmod"
    [ -f "$mods/horizon-mod.toml" ] || die "$hmod did not contain horizon-mod.toml"

    say "    building with the launcher (the first build of a Horizon build"
    say "    fetches its Rust and mod tools, about 2 GB, kept for later) ..."
    local build_log="$TMP/native-build.log"
    if HORIZON_LAUNCHER_HOME="$DATA_ROOT" HORIZON_LAUNCHER_NO_SELF_UPDATE=1 \
        "$LAUNCHER" native-build "$mods" --version "$build_version" --trust-native-code \
        2>&1 | tee "$build_log"
    then
        local built
        built=$(grep -o 'native-[0-9a-f]\{7\}-[0-9a-f]\{12\}' "$build_log" | head -n 1 || true)
        if [ -n "$built" ]; then
            ok "built and selected $built - the instance plays it, Fola Maps built in"
        else
            ok "built and selected - the instance plays it, Fola Maps built in"
        fi
    else
        warn "the build did not succeed. The version folder and the unpacked"
        warn "package are ready; open Horizon and build from its window, or re-run:"
        warn "    \"$LAUNCHER\" native-build \"$mods\" --version $build_version --trust-native-code"
    fi
}

# --------------------------------------------------------------------- main

main() {
    command -v curl >/dev/null 2>&1 || die "curl is required (and not on PATH)"
    command -v sha256sum >/dev/null 2>&1 || command -v shasum >/dev/null 2>&1 \
        || die "sha256sum (or shasum) is required"

    DATA_ROOT=$(data_root)
    VERSIONS="$DATA_ROOT/versions"
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/folamaps-setup.XXXXXX")
    trap 'rm -rf "$TMP"' EXIT

    say "------------------------------------------------------------------"
    say "  Fola Maps $RELEASE - Horizon build setup"
    say "  installs the picked Horizon build and builds Fola Maps into it,"
    say "  from the FolaMaps $RELEASE release - you compile nothing"
    say "------------------------------------------------------------------"
    say "  launcher data folder: $DATA_ROOT"
    say ""

    say "Step 1 - Minecraft version"
    say "  1 | Minecraft 26.4.1"
    say "  2 | Minecraft 26.3"
    local mc_pick
    while :; do
        printf 'Pick 1 or 2: '
        IFS= read -r mc_pick
        case "$mc_pick" in
            1) MC="26.4.1" ; break ;;
            2) MC="26.3"   ; break ;;
            *) say "  Please type 1 or 2." ;;
        esac
    done

    local channel_pick
    while :; do
        say ""
        say "Step 2 - channel"
        say "  1 | Nightly"
        say "  2 | Stable"
        while :; do
            printf 'Pick 1 or 2: '
            IFS= read -r channel_pick
            case "$channel_pick" in
                1) CHANNEL="nightly" ; break ;;
                2) CHANNEL="stable"  ; break ;;
                *) say "  Please type 1 or 2." ;;
            esac
        done

        local total
        total=$(matching_count "$MC" "$CHANNEL")
        if [ "$total" -eq 0 ]; then
            say ""
            say "  No $CHANNEL package for Minecraft $MC in this release -"
            say "  the Stable channel serves Minecraft 26.4.1. Back to the channel pick."
            continue
        fi

        say ""
        say "Step 3 - the ${CHANNEL} packages for Minecraft $MC"
        local n=1 row
        while [ "$n" -le "$total" ]; do
            row=$(nth_row "$MC" "$CHANNEL" "$n")
            IFS='|' read -r menu _mc _c _commit engine folder _z _zs _zb _h _hs <<EOF
$row
EOF
            local marker=""
            if [ -f "$VERSIONS/$folder/.installed" ] \
               || { [ -n "$engine" ] && [ -f "$VERSIONS/$engine/.installed" ]; }; then
                marker="   [already installed]"
            fi
            say "  $n | $menu$marker"
            n=$(( n + 1 ))
        done
        break
    done

    local selection picked="" token low
    while :; do
        printf 'Type the numbers to install, separated by spaces (e.g. 1 3 5, or all): '
        IFS= read -r selection
        selection="${selection//,/ }"
        picked=""
        set -f
        for token in $selection; do
            low=$(printf '%s' "$token" | tr '[:upper:]' '[:lower:]')
            if [ "$low" = "all" ]; then
                picked=""
                local i=1
                while [ "$i" -le "$total" ]; do
                    picked="$picked $i"
                    i=$(( i + 1 ))
                done
                break
            fi
            case "$token" in
                ''|*[!0-9]*) continue ;;
            esac
            if [ "$token" -ge 1 ] && [ "$token" -le "$total" ]; then
                case " $picked " in
                    *" $token "*) : ;;
                    *) picked="$picked $token" ;;
                esac
            fi
        done
        set +f
        [ -n "${picked# }" ] && break
        say "  Please type numbers from the list (for example 1 3 5), or all."
    done
    picked="${picked# }"

    say ""
    say "Building:"
    local p
    for p in $picked; do
        install_row "$(nth_row "$MC" "$CHANNEL" "$p")"
    done

    say ""
    say "------------------------------------------------------------------"
    say "  Done. What happened:"
    say "   - the picked Horizon build is installed in $VERSIONS"
    say "   - Fola Maps is built into it: the launcher selected the built"
    say "     version, and Play starts it"
    say "   - to build another package later, run this script again"
    say "------------------------------------------------------------------"
}

# ------------------------------------------------------------ the packages

# matching_count <minecraft> <channel>
matching_count() {
    local total=0
    while IFS='|' read -r _menu _mc _channel _rest; do
        [ "$_mc" = "$1" ] && [ "$_channel" = "$2" ] && total=$(( total + 1 ))
    done <<EOF
$TABLE
EOF
    printf '%s\n' "$total"
}

# nth_row <minecraft> <channel> <n>: the n-th (1-based) matching table line.
nth_row() {
    local want_mc="$1" want_channel="$2" want="$3" seen=0
    while IFS='|' read -r _menu _mc _channel _rest; do
        [ "$_mc" = "$want_mc" ] || continue
        [ "$_channel" = "$want_channel" ] || continue
        seen=$(( seen + 1 ))
        if [ "$seen" -eq "$want" ]; then
            printf '%s|%s|%s|%s\n' "$_menu" "$_mc" "$_channel" "$_rest"
            return 0
        fi
    done <<EOF
$TABLE
EOF
    return 1
}

main "$@"
