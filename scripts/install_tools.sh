#!/usr/bin/env bash

# ============================================================
# ATOM Workstation
# Dependency installer
# Target: Ubuntu 24.04 LTS / x86_64 / WSL2
# ============================================================

set -Eeuo pipefail
shopt -s inherit_errexit

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANIFEST="$ROOT/manifest.toml"
LOCAL_BIN="$HOME/.local/bin"


# ------------------------------------------------------------
# Helpers
# ------------------------------------------------------------

section() {
    printf '\n========================================\n'
    printf ' ATOM | %s\n' "$1"
    printf '========================================\n'
}

manifest_get() {
    python3 - "$MANIFEST" "$1" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as f:
    value = tomllib.load(f)

for key in sys.argv[2].split("."):
    value = value[key]

if isinstance(value, list):
    print("\n".join(value))
else:
    print(value)
PY
}

version_matches() {
    local tool="$1"
    local version="$2"
    local output

    command -v "$tool" >/dev/null 2>&1 || return 1

    output="$("$tool" --version 2>&1)" || return 1

    # Match the complete release token on the tool's version line.
    local first=${output%%$'\n'*} name=${tool##*/}
    case "$name" in
        yazi|ya)
            output=${output#*$'\n'}
            first=${output%%$'\n'*}
            first=${first##*Version: }
            ;;
        nvim) first=${first#NVIM } ;;
        zellij|uv|uvx) first=${first#"$name "} ;;
    esac
    first=${first#v}
    [[ "${first%% *}" == "$version" ]]
}

download_asset() {
    local name="$1"
    local repository tag filename checksum url destination

    repository="$(manifest_get "tools.$name.repository")"
    tag="$(manifest_get "assets.$name.tag")"
    filename="$(manifest_get "assets.$name.filename")"
    checksum="$(manifest_get "assets.$name.sha256")"

    url="$repository/releases/download/$tag/$filename"
    destination="$TMP_DIR/$filename"

    echo "[DOWNLOAD] $filename" >&2

    curl \
        --fail \
        --location \
        --retry 3 \
        --connect-timeout 30 \
        --proto '=https' \
        --proto-redir '=https' \
        --output "$destination" \
        "$url" || {
            echo "[ERROR] Download failed: $filename" >&2
            return 1
        }

    echo "[VERIFY] SHA-256 checksum" >&2

    if ! printf '%s  %s\n' "$checksum" "$destination" |
        sha256sum --check --status; then

        echo "[ERROR] Checksum mismatch: $filename" >&2
        return 1
    fi

    echo "[OK] Checksum verified" >&2

    printf '%s\n' "$destination"
}

# Move the destination itself, including dangling links, into a unique sibling.
backup_target() {
    local target=$1 directory
    shift
    if [[ -e "$target" || -L "$target" ]]; then
        directory=$("$@" mktemp -d -- "${target}.pre-atom.XXXXXXXX")
        "$@" mv -T -- "$target" "$directory/original"
        echo "[BACKUP] $target -> $directory/original"
    fi
}

require_version() {
    if ! version_matches "$1" "$2"; then
        echo "[ERROR] Expected $1 version $2" >&2
        return 1
    fi
    echo "[OK] $1 $2"
}

obsidian_version() {
    dpkg-query -W -f='${db:Status-Status} ${Version}' obsidian
}

check_versions() {
    local tool pin version tag actual failures=0
    for tool in nvim zellij yazi ya uv uvx quarto node npm; do
        pin=$tool
        case "$tool" in ya) pin=yazi ;; uvx) pin=uv ;; esac
        version=$(manifest_get "tools.$pin.version")
        require_version "$tool" "$version" || failures=1
    done

    version=$(manifest_get tools.obsidian.version)
    if actual=$(obsidian_version) && [[ "$actual" == "installed $version" ]]; then
        echo "[OK] Obsidian $version"
    else
        echo "[ERROR] Expected installed Obsidian $version" >&2
        failures=1
    fi

    version=$(manifest_get tools.nvm.version)
    if [[ -s "$HOME/.nvm/nvm.sh" ]] &&
        tag=$(git -C "$HOME/.nvm" describe --tags --exact-match) &&
        [[ "$tag" == "v$version" ]]; then
        echo "[OK] NVM $version"
    else
        echo "[ERROR] Expected NVM v$version" >&2
        failures=1
    fi

    # Inspect installed package metadata without launching agent CLIs.
    local packages
    packages=$(npm ls -g --depth=0 --json --offline) || {
        echo "[ERROR] Could not verify global npm packages" >&2
        return 1
    }
    python3 - "$MANIFEST" "$packages" <<'PYTHON' || failures=1
import json
import sys
import tomllib

with open(sys.argv[1], "rb") as file:
    manifest = tomllib.load(file)
installed = json.loads(sys.argv[2]).get("dependencies", {})
required = manifest["npm_packages"]
failed = False
for name, version in (manifest["optional_npm_packages"] | required).items():
    if name not in required and name not in installed:
        continue
    actual = installed.get(name, {}).get("version")
    if actual == version:
        print(f"[OK] {name} {version}")
    else:
        print(f"[ERROR] {name}: expected {version}, found {actual}")
        failed = True
sys.exit(failed)
PYTHON
    return "$failures"
}

if [[ "${1:-}" == --check-versions ]]; then
    # Read-only verification, with no npm credentials, logs or update checks.
    export npm_config_userconfig=/dev/null npm_config_globalconfig=/dev/stdin
    export npm_config_logs_max=0 npm_config_update_notifier=false
    check_versions </dev/null
    exit 0
fi

export PATH="$LOCAL_BIN:/opt/nvim-linux-x86_64/bin:$PATH"

# Temporary downloads are removed when the script exits.
TMP_DIR="$(mktemp -d)"

trap 'rm -rf -- "$TMP_DIR"' EXIT
trap 'echo "[ERROR] Installation failed at line $LINENO" >&2' ERR

# ------------------------------------------------------------
# Preflight
# ------------------------------------------------------------

section "Preflight checks"

if [[ "$EUID" -eq 0 ]]; then
    echo "Run this installer as a regular user, not root."
    exit 1
fi

source /etc/os-release

if [[ "$ID" != "ubuntu" || "$VERSION_ID" != "24.04" ]]; then
    echo "Supported platform: Ubuntu 24.04 LTS"
    exit 1
fi

if [[ "$(uname -m)" != "x86_64" ]]; then
    echo "Supported architecture: x86_64"
    exit 1
fi

if ! grep -qi microsoft /proc/sys/kernel/osrelease; then
    echo "This installer targets Windows Subsystem for Linux."
    exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to read manifest.toml."
    exit 1
fi

if [[ ! -f "$MANIFEST" ]]; then
    echo "Manifest not found: $MANIFEST"
    exit 1
fi

mkdir -p "$LOCAL_BIN" "$HOME/projects"

echo "[OK] Platform checks passed"

# Request administrator authorization.
sudo -v

# ------------------------------------------------------------
# Ubuntu packages
# ------------------------------------------------------------

section "System packages"

PACKAGE_LIST="$(manifest_get apt.packages)"
mapfile -t APT_PACKAGES <<< "$PACKAGE_LIST"

sudo apt-get update
sudo apt-get install -y "${APT_PACKAGES[@]}"

# Ubuntu packages fd as fdfind.
if [[ ! -e "$LOCAL_BIN/fd" && ! -L "$LOCAL_BIN/fd" ]]; then
    ln -s "$(command -v fdfind)" "$LOCAL_BIN/fd"
fi

echo "[OK] System packages installed"

# ------------------------------------------------------------
# Neovim
# ------------------------------------------------------------

section "Neovim"

VERSION="$(manifest_get tools.nvim.version)"

if version_matches nvim "$VERSION"; then
    echo "[SKIP] Neovim $VERSION already installed"
else
    ARCHIVE="$(download_asset nvim)"

    mkdir -p "$TMP_DIR/nvim"

    tar -xzf "$ARCHIVE" -C "$TMP_DIR/nvim"

    TARGET="/opt/nvim-linux-x86_64"

    require_version "$TMP_DIR/nvim/nvim-linux-x86_64/bin/nvim" "$VERSION"
    backup_target "$TARGET" sudo
    sudo mv -T "$TMP_DIR/nvim/nvim-linux-x86_64" "$TARGET"

    echo "[OK] Neovim installed"
fi

# ------------------------------------------------------------
# Zellij
# ------------------------------------------------------------

section "Zellij"

VERSION="$(manifest_get tools.zellij.version)"

if version_matches zellij "$VERSION"; then
    echo "[SKIP] Zellij $VERSION already installed"
else
    ARCHIVE="$(download_asset zellij)"

    mkdir -p "$TMP_DIR/zellij"

    tar -xzf "$ARCHIVE" -C "$TMP_DIR/zellij"

    require_version "$TMP_DIR/zellij/zellij" "$VERSION"
    backup_target "$LOCAL_BIN/zellij"
    install -T -m 755 "$TMP_DIR/zellij/zellij" "$LOCAL_BIN/zellij"

    echo "[OK] Zellij installed"
fi

# ------------------------------------------------------------
# Zellij datetime plugin
# ------------------------------------------------------------

section "Zellij datetime plugin"

VERSION="$(manifest_get tools.zellij_datetime.version)"
CHECKSUM="$(manifest_get assets.zellij_datetime.sha256)"
PLUGIN_DIR="$HOME/.config/zellij/plugins"
TARGET="$PLUGIN_DIR/zellij-datetime.wasm"

if [[ -f "$TARGET" && ! -L "$TARGET" ]] &&
    printf "%s  %s\n" "$CHECKSUM" "$TARGET" |
    sha256sum --check --status; then

    echo "[SKIP] Zellij datetime $VERSION already installed"
else
    WASM="$(download_asset zellij_datetime)"

    mkdir -p "$PLUGIN_DIR"
    backup_target "$TARGET"
    install -T -m 644 "$WASM" "$TARGET"

    echo "[OK] Zellij datetime $VERSION installed"
fi

# ------------------------------------------------------------
# Yazi
# ------------------------------------------------------------

section "Yazi"

VERSION="$(manifest_get tools.yazi.version)"

if version_matches yazi "$VERSION" && version_matches ya "$VERSION"; then
    echo "[SKIP] Yazi $VERSION already installed"
else
    ARCHIVE="$(download_asset yazi)"

    mkdir -p "$TMP_DIR/yazi"

    unzip -q "$ARCHIVE" -d "$TMP_DIR/yazi"

    YAZI_BIN="$(find "$TMP_DIR/yazi" -type f -name yazi -print -quit)"
    YA_BIN="$(find "$TMP_DIR/yazi" -type f -name ya -print -quit)"

    require_version "$YAZI_BIN" "$VERSION"
    require_version "$YA_BIN" "$VERSION"
    backup_target "/usr/local/bin/yazi" sudo
    backup_target "/usr/local/bin/ya" sudo

    sudo install -T -m 755 "$YAZI_BIN" /usr/local/bin/yazi
    sudo install -T -m 755 "$YA_BIN" /usr/local/bin/ya

    echo "[OK] Yazi installed"
fi

# ------------------------------------------------------------
# uv
# ------------------------------------------------------------

section "uv"

VERSION="$(manifest_get tools.uv.version)"

if version_matches uv "$VERSION" && version_matches uvx "$VERSION"; then
    echo "[SKIP] uv $VERSION already installed"
else
    ARCHIVE="$(download_asset uv)"

    mkdir -p "$TMP_DIR/uv"

    tar -xzf "$ARCHIVE" -C "$TMP_DIR/uv"

    UV_BIN="$(find "$TMP_DIR/uv" -type f -name uv -print -quit)"
    UVX_BIN="$(find "$TMP_DIR/uv" -type f -name uvx -print -quit)"

    require_version "$UV_BIN" "$VERSION"
    require_version "$UVX_BIN" "$VERSION"
    backup_target "$LOCAL_BIN/uv"
    backup_target "$LOCAL_BIN/uvx"

    install -T -m 755 "$UV_BIN" "$LOCAL_BIN/uv"
    install -T -m 755 "$UVX_BIN" "$LOCAL_BIN/uvx"

    echo "[OK] uv installed"
fi

# ------------------------------------------------------------
# Quarto
# ------------------------------------------------------------

section "Quarto"

VERSION="$(manifest_get tools.quarto.version)"

if version_matches quarto "$VERSION"; then
    echo "[SKIP] Quarto $VERSION already installed"
else
    PACKAGE="$(download_asset quarto)"

    chmod 644 "$PACKAGE"

    sudo apt-get install -y "$PACKAGE"

    echo "[OK] Quarto installed"
fi

# ------------------------------------------------------------
# Obsidian
# ------------------------------------------------------------

section "Obsidian"

VERSION="$(manifest_get tools.obsidian.version)"

# Do not use obsidian --version.
# It may launch the graphical application.

INSTALLED_VERSION="$(
    obsidian_version 2>/dev/null || true
)"

if [[ "$INSTALLED_VERSION" == "installed $VERSION" ]]; then
    echo "[SKIP] Obsidian $VERSION already installed"
else
    PACKAGE="$(download_asset obsidian)"

    chmod 644 "$PACKAGE"

    sudo apt-get install -y "$PACKAGE"

    echo "[OK] Obsidian installed"
fi

# ------------------------------------------------------------
# NVM and Node.js
# ------------------------------------------------------------

section "NVM and Node.js"

export NVM_DIR="$HOME/.nvm"

NVM_VERSION="$(manifest_get tools.nvm.version)"
NODE_VERSION="$(manifest_get tools.node.version)"
NPM_VERSION="$(manifest_get tools.npm.version)"
NVM_REPOSITORY="$(manifest_get tools.nvm.repository)"

if [[ ! -d "$NVM_DIR" ]]; then

    git clone \
        --depth 1 \
        --branch "v$NVM_VERSION" \
        "$NVM_REPOSITORY" \
        "$NVM_DIR"

elif [[ ! -s "$NVM_DIR/nvm.sh" ]]; then

    echo "[ERROR] Existing NVM directory is incomplete"
    exit 1

else

    CURRENT_NVM_TAG="$(
        git -C "$NVM_DIR" describe --tags --exact-match 2>/dev/null || true
    )"

    if [[ "$CURRENT_NVM_TAG" != "v$NVM_VERSION" ]]; then
        echo "[ERROR] Existing NVM version differs from manifest."
        echo "Review the existing installation before continuing."
        exit 1
    fi

    echo "[SKIP] NVM already installed"

fi

# NVM shell functions may reference unset variables.
set +u
source "$NVM_DIR/nvm.sh"

nvm install "$NODE_VERSION"
nvm use "$NODE_VERSION"
nvm alias default "$NODE_VERSION"
set -u

if [[ "$(npm --version)" != "$NPM_VERSION" ]]; then
    npm install -g "npm@$NPM_VERSION"
fi

echo "[OK] Node.js $(node --version)"
echo "[OK] npm $(npm --version)"

# ------------------------------------------------------------
# Global npm packages
# ------------------------------------------------------------

section "Global agent tools"

NPM_PACKAGES="$(
    python3 - "$MANIFEST" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as f:
    manifest = tomllib.load(f)

for name, version in manifest["npm_packages"].items():
    print(f"{name}@{version}")
PY
)"

mapfile -t GLOBAL_PACKAGES <<< "$NPM_PACKAGES"

for package in "${GLOBAL_PACKAGES[@]}"; do

    if npm list -g --depth=0 "$package" >/dev/null 2>&1; then
        echo "[SKIP] $package already installed"
    else
        npm install -g "$package"
        echo "[OK] $package"
    fi

done

# ------------------------------------------------------------
# Browser automation
# ------------------------------------------------------------

section "Agent Browser"

agent-browser install --with-deps

agent-browser doctor

# ------------------------------------------------------------
# Version validation
# ------------------------------------------------------------

section "Dependency validation"

check_versions

for tool in claude codex ccusage agent-browser; do

    if command -v "$tool" >/dev/null 2>&1; then
        echo "[OK] $tool available"
    else
        echo "[ERROR] Missing command: $tool"
        exit 1
    fi

done

section "Dependency installation complete"

echo "All required software is installed."
echo "Configuration deployment is handled separately."
