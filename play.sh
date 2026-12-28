#!/usr/bin/env bash
# Starts LEGO Island. The first run copies the game from your disc image.
set -u
HERE=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd -P)
. "$HERE/lib/common.sh"

usage() {
    cat <<'T'
./play.sh            start the game (sets it up first if needed)
./play.sh --setup    only set it up
./play.sh --full     full screen, from now on (this is the standard)
./play.sh --window   in a window, from now on
./play.sh --check    look for problems, change nothing
./play.sh --update   get the newest version (only in a copy made with git clone)
./play.sh --reset    remove the copied game and the settings; keeps your saves
T
}

check() {
    local img m ok=0
    preflight || ok=1
    m=$(missing); [ -z "$m" ] || { say "$m"; ok=1; }
    [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || { say "No desktop session found; the game needs one."; ok=1; }
    if img=$(find_image); then say "Disc image: ${img#"$HERE"/}"; else say "Disc image: none (only needed for setup)"; fi
    if ready; then say "Game: installed"; else say "Game: not installed yet"; fi
    say "Saved players: $(find "$SAVES" -type f -iname 'G*.GS' 2>/dev/null | wc -l) in $SAVES"
    if [ $ok = 0 ]; then say "All good."; else say "There are problems; see above."; fi
    return $ok
}

run_game() {
    local m; m=$(missing); [ -z "$m" ] || die "$m"
    [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || die "No desktop session found; the game needs one."
    mkdir -p "$MINE" "$SAVES" || die "Cannot write in $MINE"
    exec 8> "$MINE/lock"; flock -n 8 || die "LEGO Island is already running."
    settings
    # What the graphics driver and the game keep for themselves stays here too.
    XDG_DATA_HOME=$MINE/home XDG_CACHE_HOME=$MINE/home "$BIN" --ini "$INI" > "$MINE/log.txt" 2>&1
}

case ${1:-} in
    -h|--help) usage ;;
    --check) check ;;
    --setup) setup ;;
    --full) setup; mkdir -p "$MINE"; settings; ini 'full screen' true; run_game ;;
    --window) setup; mkdir -p "$MINE"; settings; ini 'full screen' false; ini 'horizontal resolution' 1280; ini 'vertical resolution' 720; run_game ;;
    --update) can_update || die "This folder was not made with git clone. Download the newest version instead; your saves/ and disc/ can be copied over."; update_scripts ;;
    --reset)
        [ -O "$DATA" ] || [ ! -e "$DATA" ] || die "Only $(stat -c %U "$DATA"), who installed the game, can remove it."
        [ ! -d "$DATA" ] || { exec 8> "$DATA/lock"; flock -n 8 || die "LEGO Island is running."; }
        rm -rf "$DATA"; say "Removed the copied game and the settings. Your saves are still in saves/." ;;
    '') setup; run_game ;;
    *) usage; exit 2 ;;
esac
