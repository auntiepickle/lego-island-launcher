#!/usr/bin/env bash
# LEGO Island: setup menu. It only offers what works on this PC.
set -u
HERE=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd -P)
. "$HERE/lib/common.sh"
. "$HERE/lib/hooks.sh"

LABELS=() ACTIONS=()
opt() { LABELS+=("$1"); ACTIONS+=("$2"); }
build_menu() {
    LABELS=() ACTIONS=()
    if ready; then opt "Play LEGO Island" play; opt "Play in a window" play_window; opt "Play full screen" play_full
    else opt "Set up LEGO Island" setup_it; fi
    if has_omarchy; then
        if omarchy_added; then opt "Remove from Omarchy" remove_omarchy; else opt "Add to Omarchy (launcher and game mode)" add_omarchy; fi
    elif has_launcher; then
        if launcher_added; then opt "Remove from the app launcher" remove_launcher; else opt "Add to the app launcher" add_launcher; fi
    fi
    if has_steam && ! steam_added; then opt "Add to Steam" add_steam; fi
    if can_update; then opt "Get the newest version" update; fi
    opt "Check for problems" check
    if [ -O "$DATA" ]; then opt "Reset (keeps your saves)" reset; fi
}
play()        { "$HERE/play.sh"; }
play_window() { "$HERE/play.sh" --window; }
play_full()   { "$HERE/play.sh" --full; }
setup_it()    { "$HERE/play.sh" --setup; }
update()      { "$HERE/play.sh" --update; }
check()       { "$HERE/play.sh" --check; }
reset() {
    local a; read -rp "Remove the copied game and the settings from this folder? Saves stay. [y/N] " a
    case $a in [yY]*) "$HERE/play.sh" --reset ;; *) say "Nothing changed." ;; esac
}

menu() {
    local i n
    trap : INT      # Ctrl+C ends what runs, not the menu
    while :; do
        build_menu
        printf '\n  LEGO Island\n  -----------\n'
        for i in "${!LABELS[@]}"; do printf '  %d) %s\n' $((i + 1)) "${LABELS[i]}"; done
        printf '  q) Quit\n\n'
        read -rp "  Choose: " n || { echo; return 0; }
        case $n in
            [qQ]*) return 0 ;;
            [1-9]|[1-9][0-9]) if [ "$n" -le ${#LABELS[@]} ]; then echo; "${ACTIONS[n-1]}"; else say "  No such option."; fi ;;
            '') ;;
            *) say "  No such option." ;;
        esac
    done
}

# Everything this PC has, without questions; what is there already is left alone.
add_all() {
    if has_omarchy; then add_omarchy; elif has_launcher; then add_launcher; fi
    if has_steam && ! steam_added; then add_steam; fi
}
need() { "$1" || die "$2"; }
case ${1:-} in
    '') [ -t 0 ] || { say "Run this in a terminal, or see ./install.sh --help"; exit 2; }; menu ;;
    --add-launcher) need has_launcher "No desktop found here."; add_launcher ;;
    --remove-launcher) remove_launcher ;;
    --add-omarchy) need has_omarchy "This is not Omarchy."; add_omarchy ;;
    --remove-omarchy) need has_omarchy "This is not Omarchy."; remove_omarchy ;;
    --add-all) add_all ;;
    --add-steam) need has_steam "Steam is not installed here (Flatpak Steam cannot reach this folder)."; add_steam ;;
    *)  say "./install.sh                 menu"
        say "./install.sh --add-all       add the game to the launcher, Omarchy and Steam, whichever this PC has"
        ! has_launcher || say "./install.sh --add-launcher | --remove-launcher"
        ! has_omarchy  || say "./install.sh --add-omarchy | --remove-omarchy"
        ! has_steam    || say "./install.sh --add-steam" ;;
esac
