# Optional extras outside this folder: app launcher, Omarchy, Steam.
# Each has a test for "does this PC have it", so menus show only what works.
APPS=${XDG_DATA_HOME:-$REAL_HOME/.local/share}/applications
ENTRY=$APPS/lego-island-1997.desktop
OMARCHY_RULE=${XDG_STATE_HOME:-$REAL_HOME/.local/state}/omarchy/toggles/hypr/lego-island-1997.lua

has_launcher() { [ -n "${XDG_CURRENT_DESKTOP:-}" ] || [ -d "$APPS" ]; }
has_omarchy()  { have omarchy && [ -d "${OMARCHY_RULE%/*}" ]; }
steam_root() {
    local d; for d in "$REAL_HOME/.local/share/Steam" "$REAL_HOME/.steam/steam"; do
        [ -d "$d/userdata" ] && { printf '%s' "$d"; return 0; }
    done; return 1
}
has_steam() { have steam && steam_root >/dev/null; }

# A quoted argument of a desktop file's Exec line, and a plain string value.
desk_exec()  { printf '%s' "$1" | sed -e 's/[\\"`$]/\\&/g' -e 's/\\/\\\\/g' -e 's/%/%%/g'; }
desk_value() { printf '%s' "$1" | sed -e 's/\\/\\\\/g'; }

launcher_added() { [ -f "$ENTRY" ] && grep -qxF "X-LegoIsland-Folder=$(desk_value "$HERE")" "$ENTRY"; }
add_launcher() {
    mkdir -p "$APPS" || return 1
    cat > "$ENTRY.new" <<D
[Desktop Entry]
Type=Application
Name=LEGO Island
Comment=The 1997 PC game
Exec="$(desk_exec "$HERE/play.sh")"
Icon=$(desk_value "$HERE/assets/icon.svg")
Terminal=false
Categories=Game;AdventureGame;
StartupWMClass=org.legoisland.Isle
X-LegoIsland-Folder=$(desk_value "$HERE")
D
    chmod 644 "$ENTRY.new" && mv "$ENTRY.new" "$ENTRY"
    ! have update-desktop-database || update-desktop-database -q "$APPS" 2>/dev/null
    say "Added LEGO Island to your app launcher."
}
remove_launcher() { rm -f "$ENTRY"; say "Removed LEGO Island from your app launcher."; }

omarchy_added() { launcher_added && [ -f "$OMARCHY_RULE" ]; }
add_omarchy() {
    add_launcher || return 1
    cat > "$OMARCHY_RULE" <<'L'
-- Added by LEGO Island (1997). Marks its window as a game, so Omarchy keeps the
-- screen awake while it is fullscreen. Delete this file to undo it.
o.window("^org\\.legoisland\\.Isle$", { tag = "+game" })
L
    ! have hyprctl || hyprctl reload >/dev/null 2>&1
    say "Omarchy now treats LEGO Island as a game."
}
remove_omarchy() { rm -f "$OMARCHY_RULE"; ! have hyprctl || hyprctl reload >/dev/null 2>&1; remove_launcher; }

steam_added() { grep -aqsF "$HERE/play.sh" "$(steam_root)"/userdata/*/config/shortcuts.vdf; }
urlencode() { local LC_ALL=C s=$1 i ch; for ((i = 0; i < ${#s}; i++)); do ch=${s:i:1}; case $ch in [a-zA-Z0-9.~_-]) printf %s "$ch" ;; *) printf '%%%02X' "'$ch" ;; esac; done; }
add_steam() {
    # Steam takes name, icon and command from the launcher entry; without a
    # launcher, a copy inside this folder does the same job.
    local f=$ENTRY own=
    launcher_added || { own=$DATA/steam; mkdir -p "$own"; APPS=$own ENTRY=$own/lego-island-1997.desktop add_launcher >/dev/null; f=$own/lego-island-1997.desktop; }
    chmod +x "$f"
    : > /tmp/addnonsteamgamefile        # Steam accepts the link only if this exists
    (setsid steam "steam://addnonsteamgame/$(urlencode "$f")" >/dev/null 2>&1 &)
    say "Asked Steam to add LEGO Island. It appears in your library under Non-Steam;"
    say "to remove it later, right-click it there > Manage > Remove."
}
