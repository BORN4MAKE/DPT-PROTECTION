#!/data/data/com.termux/files/usr/bin/bash
# ==========================================================
#   B4M DPT — Installer (single command setup)
#   Channel : @DEMONICMODZ
#   Admin   : @BORN4MAKE
# ==========================================================
set -u

SCRIPT_SOURCE="${BASH_SOURCE[0]:-$0}"
SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_SOURCE")" && pwd)"

BASE="$HOME/.B4M-dpt"
TMP="$BASE/tmp"
EXTRACT="$BASE/runtime"
CONFIG="$BASE/config"
API="https://api.github.com/repos/luoyesiqiu/dpt-shell/releases/latest"
LAUNCHER_SRC="$SCRIPT_DIR/dpt"
TOOL_VERSION="3.2.0"

BOLD=""; RESET=""; GREEN=""; RED=""; CYAN=""; YELLOW=""
if [ -t 1 ]; then
    BOLD="$(printf '\033[1m')"
    RESET="$(printf '\033[0m')"
    GREEN="$(printf '\033[32m')"
    RED="$(printf '\033[31m')"
    CYAN="$(printf '\033[36m')"
    YELLOW="$(printf '\033[33m')"
fi

box_top()  { printf "╔══════════════════════════════════════════╗\n"; }
box_mid()  { printf "╠══════════════════════════════════════════╣\n"; }
box_bot()  { printf "╚══════════════════════════════════════════╝\n"; }

box_line() {
    local raw="$1"
    local visible
    visible="$(printf '%s' "$raw" | sed -E 's/\x1b\[[0-9;]*m//g')"
    local len=${#visible}
    local width=40
    if [ "$len" -gt "$width" ]; then
        printf "║ %s ║\n" "${visible:0:$((width - 1))}…"
        return
    fi
    local pad=$((width - len))
    local spaces="" i=0
    while [ "$i" -lt "$pad" ]; do spaces="$spaces "; i=$((i + 1)); done
    printf "║ %s%s ║\n" "$raw" "$spaces"
}

CURRENT_STEP="Setup"

cleanup_partial() { rm -rf "$TMP" 2>/dev/null || true; }

die() {
    echo
    box_top
    box_line "${RED}${BOLD}INSTALL FAILED${RESET}"
    box_mid
    box_line "Step   : $CURRENT_STEP"
    box_line "Reason : $1"
    box_bot
    echo
    echo "  Channel : ${CYAN}@DEMONICMODZ${RESET}"
    echo "  Admin   : ${CYAN}@BORN4MAKE${RESET}"
    echo
    cleanup_partial
    exit 1
}

on_interrupt() {
    echo
    box_top
    box_line "${YELLOW}Install interrupted.${RESET}"
    box_mid
    box_line "Channel : @DEMONICMODZ"
    box_line "Admin   : @BORN4MAKE"
    box_bot
    cleanup_partial
    exit 130
}
trap on_interrupt INT TERM

# ---------- Helper: one-tool check + install ----------
ensure_tool() {
    local cmd="$1"
    local pkgname="$2"
    if command -v "$cmd" >/dev/null 2>&1; then
        box_line "${GREEN}[✓]${RESET} $pkgname — already installed"
        return 0
    fi
    box_line "${YELLOW}[~]${RESET} $pkgname — installing..."
    pkg install -y "$pkgname" >/dev/null 2>&1
    if command -v "$cmd" >/dev/null 2>&1; then
        box_line "${GREEN}[✓]${RESET} $pkgname — installed"
        return 0
    fi
    box_line "${RED}[✗]${RESET} $pkgname — install failed"
    return 1
}

clear 2>/dev/null || true
box_top
box_line "${BOLD}${CYAN}B4M DPT INSTALLER${RESET}"
box_line "APK / AAB Protection Setup"
box_mid
box_line "Channel : @DEMONICMODZ"
box_line "Admin   : @BORN4MAKE"
box_bot
echo

# ==========================================================
# 1) Termux check
# ==========================================================
CURRENT_STEP="Termux Check"
if ! command -v pkg >/dev/null 2>&1; then
    box_top
    box_line "${RED}${BOLD}INSTALL FAILED${RESET}"
    box_mid
    box_line "Termux not detected."
    box_line "Run this inside Termux."
    box_bot
    echo
    exit 1
fi

# ==========================================================
# 2) Storage permission — LOOP until granted
# ==========================================================
CURRENT_STEP="Storage Permission"
_attempt=0
while [ ! -d "$HOME/storage" ]; do
    _attempt=$((_attempt + 1))
    box_top
    box_line "${BOLD}STORAGE PERMISSION${RESET}"
    box_mid
    if [ "$_attempt" -eq 1 ]; then
        box_line "${YELLOW}[!]${RESET} Requesting permission..."
    else
        box_line "${YELLOW}[!]${RESET} Retry #${_attempt} — requesting..."
    fi
    box_bot
    echo "  → Android popup aayega. 'Allow' dabao."
    echo
    termux-setup-storage
    _wait=0
    while [ ! -d "$HOME/storage" ] && [ "$_wait" -lt 30 ]; do
        sleep 1
        _wait=$((_wait + 1))
    done
    if [ ! -d "$HOME/storage" ]; then
        echo
        echo "  ${RED}[✗]${RESET} Permission not granted yet."
        echo "  ${YELLOW}[~]${RESET} Asking again in 2 seconds..."
        echo
        sleep 2
    fi
done

box_top
box_line "${BOLD}STORAGE PERMISSION${RESET}"
box_mid
box_line "${GREEN}[✓]${RESET} Storage permission granted"
box_bot
echo

# ==========================================================
# 3) Network check
# ==========================================================
CURRENT_STEP="Network Check"
box_top
box_line "${BOLD}NETWORK CHECK${RESET}"
box_mid
if curl -fsS --connect-timeout 10 -o /dev/null "https://api.github.com" 2>/dev/null; then
    box_line "${GREEN}[✓]${RESET} Internet OK"
else
    box_bot
    die "No internet connection."
fi

# ==========================================================
# 4) Disk space check
# ==========================================================
CURRENT_STEP="Disk Space"
AVAIL_KB=$(df "$HOME" 2>/dev/null | awk 'NR==2 {print $4}')
if [ -n "${AVAIL_KB:-}" ] && [ "$AVAIL_KB" -lt 204800 ] 2>/dev/null; then
    box_bot
    die "Need at least 200MB free storage."
fi
box_line "${GREEN}[✓]${RESET} Storage space OK"
box_bot
echo

# ==========================================================
# 5) Dependencies — one by one
# ==========================================================
CURRENT_STEP="Dependencies"
box_top
box_line "${BOLD}DEPENDENCY CHECK${RESET}"
box_mid

pkg update -y >/dev/null 2>&1 || true
box_line "${GREEN}[✓]${RESET} Package list updated"

ensure_tool git    git         || { box_bot; die "git install failed"; }
ensure_tool java   openjdk-21  || { box_bot; die "java install failed"; }
ensure_tool curl   curl        || { box_bot; die "curl install failed"; }
ensure_tool wget   wget        || { box_bot; die "wget install failed"; }
ensure_tool unzip  unzip       || { box_bot; die "unzip install failed"; }

if java -version >/dev/null 2>&1; then
    box_line "${GREEN}[✓]${RESET} Java runtime working"
else
    box_bot
    die "Java installed but not working."
fi
box_bot
echo

# ==========================================================
# 6) Fetch engine release info
# ==========================================================
CURRENT_STEP="Fetch Release"
box_top
box_line "${BOLD}DOWNLOAD ENGINE${RESET}"
box_mid

mkdir -p "$TMP"
RELEASE="$TMP/release.json"

if curl -fL --retry 5 --retry-delay 2 --connect-timeout 20 \
    -H "Accept: application/vnd.github+json" \
    "$API" -o "$RELEASE" 2>/dev/null; then
    box_line "${GREEN}[✓]${RESET} Release info fetched"
else
    box_bot
    die "Could not reach GitHub releases."
fi

ASSET_URL=$(
    grep -oE '"browser_download_url"[[:space:]]*:[[:space:]]*"[^"]+\.zip"' "$RELEASE" 2>/dev/null |
    sed -E 's/.*"browser_download_url"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/' |
    head -n 1
)
RELEASE_TAG=$(
    grep -oE '"tag_name"[[:space:]]*:[[:space:]]*"[^"]+"' "$RELEASE" 2>/dev/null |
    sed -E 's/.*"tag_name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/' |
    head -n 1
)

[ -z "$ASSET_URL" ] && { box_bot; die "No .zip asset in latest release."; }
box_line "${GREEN}[✓]${RESET} Package: ${RELEASE_TAG:-unknown}"

# ==========================================================
# 7) Download engine zip
# ==========================================================
CURRENT_STEP="Download Package"
ZIP="$TMP/dpt-shell.zip"
rm -f "$ZIP"
if curl -fL --retry 5 --retry-delay 3 --connect-timeout 20 --max-time 1800 \
    -o "$ZIP" "$ASSET_URL" 2>/dev/null; then
    box_line "${GREEN}[✓]${RESET} Downloaded"
else
    box_bot
    die "Download failed."
fi

[ -s "$ZIP" ] || { box_bot; die "Downloaded file is empty."; }

# ==========================================================
# 8) Verify zip
# ==========================================================
CURRENT_STEP="Verify Package"
if unzip -t "$ZIP" >/dev/null 2>&1; then
    box_line "${GREEN}[✓]${RESET} Integrity OK"
else
    box_bot
    die "Package corrupted."
fi
box_bot
echo

# ==========================================================
# 9) Extract
# ==========================================================
CURRENT_STEP="Extract"
box_top
box_line "${BOLD}INSTALL${RESET}"
box_mid

rm -rf "$EXTRACT"
mkdir -p "$EXTRACT"

if unzip -q "$ZIP" -d "$EXTRACT"; then
    box_line "${GREEN}[✓]${RESET} Extracted"
else
    box_bot
    die "Extract failed."
fi

JAR=$(find "$EXTRACT" -type f -name "dpt.jar" -print | head -n 1)
[ -z "$JAR" ] && { box_bot; die "dpt.jar not found in package."; }
RUNTIME_DIR="$(dirname "$JAR")"
box_line "${GREEN}[✓]${RESET} Engine located"

# ==========================================================
# 10) Config
# ==========================================================
mkdir -p "$BASE"
cat > "$CONFIG" <<EOF
DPT_JAR=$JAR
DPT_RUNTIME=$RUNTIME_DIR
DPT_ENGINE_VERSION=${RELEASE_TAG:-unknown}
TOOL_VERSION=$TOOL_VERSION
INSTALL_DIR=$SCRIPT_DIR
EOF
box_line "${GREEN}[✓]${RESET} Config saved"

# ==========================================================
# 11) Install dpt command
# ==========================================================
CURRENT_STEP="Install Command"
if [ ! -f "$LAUNCHER_SRC" ]; then
    box_bot
    die "File 'dpt' not found next to install.sh. Keep both in same folder."
fi

chmod +x "$LAUNCHER_SRC" 2>/dev/null || true
mkdir -p "$PREFIX/bin"

if cp "$LAUNCHER_SRC" "$PREFIX/bin/dpt"; then
    chmod 755 "$PREFIX/bin/dpt"
    box_line "${GREEN}[✓]${RESET} Command installed: dpt"
else
    box_bot
    die "Could not install dpt to $PREFIX/bin"
fi

cp "$LAUNCHER_SRC" "$BASE/dpt" 2>/dev/null || true
chmod 755 "$BASE/dpt" 2>/dev/null || true

box_line "${GREEN}[✓]${RESET} Cleaning temp files"
rm -rf "$TMP"
box_bot
echo

# ==========================================================
# 12) Output folder
# ==========================================================
mkdir -p "/storage/emulated/0/B4M-DPT" 2>/dev/null || true

# ==========================================================
# 13) Success
# ==========================================================
box_top
box_line "${GREEN}${BOLD}INSTALL COMPLETE${RESET}"
box_mid
box_line "Tool    : $TOOL_VERSION"
box_line "Engine  : ${RELEASE_TAG:-unknown}"
box_line "Command : dpt"
box_line "Output  : /sdcard/B4M-DPT/"
box_bot
echo
echo "  ${BOLD}Usage:${RESET}"
echo "    dpt                     interactive"
echo "    dpt /path/to/app.apk    direct"
echo
echo "  Channel : ${CYAN}@DEMONICMODZ${RESET}"
echo "  Admin   : ${CYAN}@BORN4MAKE${RESET}"
echo