# Shared by play.sh and install.sh. Sourced, not run.
DATA=$HERE/data
CD=$DATA/cd
BIN=$HERE/bin/linux-x64/bin/isle
DLL_SHA=14645225bbe81212e9bc1919cd8a692b81b8622abb6561280d99b0fc4151ce17    # English 1.1
REAL_HOME=$HOME

# Settings and saves stay in this folder. Where another user installed the game,
# each user has their own in their home folder.
if [ -e "$DATA" ] && [ ! -O "$DATA" ]; then MINE=${XDG_DATA_HOME:-$HOME/.local/share}/lego-island-1997; SAVES=$MINE/saves
else MINE=$DATA; SAVES=$HERE/saves; fi
INI=$MINE/isle.ini

have() { command -v "$1" >/dev/null 2>&1; }
say()  { printf '%s\n' "$*"; }
warn() { printf '%s\n' "$*" >&2; }
# Started from an app menu there is no terminal, so show errors as a notice.
die() {
    warn "LEGO Island: $*"
    [ -t 2 ] || ! have notify-send || notify-send -a 'LEGO Island' 'LEGO Island' "$*" 2>/dev/null
    exit 1
}

find_image() {
    local f
    while IFS= read -r -d '' f; do printf '%s' "$f"; return 0; done < <(
        find "$HERE/disc" "$HERE" -maxdepth 1 -type f \
            \( -iname '*.iso' -o -iname '*.img' -o -iname '*.bin' -o -iname '*.zip' \) \
            -size +100M -print0 2>/dev/null)
    return 1
}
ready() { [ -f "$CD/.ok" ] && [ -f "$CD/DATA/disk/LEGO/data/WORLD.WDB" ]; }

# Prints one line for each problem; returns 1 if any of them stops the setup.
preflight() {
    local bad=0 t free
    [ "$(uname -s)-$(uname -m)" = Linux-x86_64 ] || { warn "This needs a 64-bit Intel/AMD Linux PC."; bad=1; }
    [ "$(id -u)" != 0 ] || { warn "Run this as your normal user, not as root."; bad=1; }
    for t in find flock sha256sum stat ldd; do have $t || { warn "Missing program: $t"; bad=1; }; done
    ready && return $bad
    [ -w "$HERE" ] || { warn "Cannot write in this folder: $HERE"; bad=1; }
    find_image >/dev/null || { warn "Put your LEGO Island disc image (.iso, .img, .bin or .zip) in: $HERE/disc/"; bad=1; }
    free=$(df -Pm "$HERE" | awk 'NR==2{print $4}')
    [ "${free:-0}" -ge 1300 ] || { warn "Needs about 1300 MB free here; there is ${free:-0} MB."; bad=1; }
    return $bad
}

# System libraries the game needs. ldd also reports a system that is too old.
missing() {
    local out; out=$(ldd "$BIN" 2>&1)
    if grep -q "GLIBC.*not found" <<<"$out"; then say "This Linux is too old for the game: it needs glibc 2.38 (Ubuntu 24.04, Fedora 39 or newer)."
    elif grep -q 'not found' <<<"$out"; then say "Missing system libraries: $(awk '/not found/{printf "%s ", $1}' <<<"$out")"
    elif ! [ -x "$BIN" ]; then say "The game program cannot be started. Is this drive mounted without permission to run programs?"; fi
}

setup() {
    ready && return 0
    [ "$MINE" = "$DATA" ] || die "The game is not set up. $(stat -c %U "$DATA"), who installed it, has to run it once."
    preflight || die "Setup cannot start; see the lines above."
    mkdir -p "$DATA" "$HERE/saves"
    exec 9> "$DATA/setup.lock"; flock -w 60 9 || die "LEGO Island is being set up already."
    ready && return 0
    local img; img=$(find_image)
    say "* Copying the game from the disc image: ${img##*/}"
    rm -rf "$CD.new" "$CD"
    "$HERE/bin/cdfiles" "$img" "$CD.new" >/dev/null || { rm -rf "$CD.new" "$CD.new.unzip.tmp"; die "Could not read ${img##*/}."; }
    [ -f "$CD.new/DATA/disk/LEGO1.DLL" ] || { rm -rf "$CD.new"; die "${img##*/} is a CD image, but not the LEGO Island disc."; }
    [ "$(sha256sum < "$CD.new/DATA/disk/LEGO1.DLL" | cut -d' ' -f1)" = $DLL_SHA ] ||
        warn "This is not the English version 1.1 that the game program was made for. It may not work."
    : > "$CD.new/.ok"; mv "$CD.new" "$CD"; exec 9>&-
    say "* Ready"
}

# Sets one line in the [isle] part of the settings file; the rest stays as it is.
ini() { # key value
    K=$1 V=$2 awk 'function put() { print ENVIRON["K"] " = \"" ENVIRON["V"] "\""; done = 1 }
        /^\[/ { if (here && !done) put(); here = ($0 ~ /^\[isle\]/) }
        { t = $0; sub(/[ \t]*=.*/, "", t); if (here && t == ENVIRON["K"]) { if (!done) put(); next } print }
        END { if (!done) { if (!here) print "[isle]"; put() } }' "$INI" > "$INI.new" && mv "$INI.new" "$INI"
}
# The folder may have moved since the last start, so its places are written again.
settings() {
    [ -s "$INI" ] || printf '[isle]\nfull screen = "true"\nmsaa = "4"\n' > "$INI"
    ini diskpath "$CD/DATA/disk"; ini cdpath "$CD"; ini savepath "$SAVES"
}

can_update() { have git && [ -d "$HERE/.git" ] && git -C "$HERE" remote get-url origin >/dev/null 2>&1; }
update_scripts() { git -C "$HERE" pull --ff-only || die "Could not update. Nothing was changed."; say "Up to date."; }
