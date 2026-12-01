#!/usr/bin/env bash
# GambiarraInfinite Linux online installer / updater.
# Downloads the latest verified .run release from GitHub and runs it.
set -euo pipefail

REPO="mtournament/GambiarraInfiniteLinux"
DEFAULT_FEED="https://github.com/$REPO/releases/latest/download/update.json"
FEED="${GAMBIARRA_UPDATE_FEED:-${LARPCODE_UPDATE_FEED:-$DEFAULT_FEED}}"
SLUG="gambiarra-infinite"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
PREFIX="$DATA_HOME/$SLUG"
BIN_DIR="$HOME/.local/bin"
CHECK_ONLY=0
UNINSTALL=0
PASS_ARGS=()

usage() {
  cat <<EOF
Usage: $0 [options]

Downloads and installs (or updates) GambiarraInfinite for Linux (x64) from
GitHub Releases ($REPO) with SHA-256 verification.

Options:
  --prefix DIR    install directory (default: $DATA_HOME/$SLUG)
  --bin DIR       launcher directory (default: $HOME/.local/bin)
  --no-desktop    do not create a desktop entry or icon
  --check         compare installed version/build against latest GitHub release
  --force         allow reinstalling or downgrading
  --uninstall     remove the installed app files (keeps user data)
  -h, --help      show this help
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --prefix)
      PREFIX="${2:?--prefix needs a directory}"
      PASS_ARGS+=("--prefix" "$PREFIX")
      shift 2
      ;;
    --prefix=*)
      PREFIX="${1#*=}"
      PASS_ARGS+=("--prefix=$PREFIX")
      shift
      ;;
    --bin)
      BIN_DIR="${2:?--bin needs a directory}"
      PASS_ARGS+=("--bin" "$BIN_DIR")
      shift 2
      ;;
    --bin=*)
      BIN_DIR="${1#*=}"
      PASS_ARGS+=("--bin=$BIN_DIR")
      shift
      ;;
    --no-desktop|--force)
      PASS_ARGS+=("$1")
      shift
      ;;
    --check)
      CHECK_ONLY=1
      shift
      ;;
    --uninstall)
      UNINSTALL=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

case "$PREFIX" in /*) ;; *) PREFIX="$PWD/$PREFIX" ;; esac
case "$BIN_DIR" in /*) ;; *) BIN_DIR="$PWD/$BIN_DIR" ;; esac

if [ "$UNINSTALL" = 1 ]; then
  if [ -e "$PREFIX/app/resources/opencode-cli" ] && command -v python3 >/dev/null 2>&1; then
    python3 - "$PREFIX/app/resources/opencode-cli" <<'PY' >/dev/null 2>&1 || true
import os, signal, sys, time
target = os.path.realpath(sys.argv[1])
pids = []
for entry in os.listdir("/proc"):
    if not entry.isdigit():
        continue
    pid = int(entry)
    if pid in (os.getpid(), os.getppid()):
        continue
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            argv = [a.decode("utf-8", "ignore") for a in f.read().split(b"\0") if a]
        exe = os.path.realpath(f"/proc/{pid}/exe") if os.path.exists(f"/proc/{pid}/exe") else ""
        if (argv and os.path.realpath(argv[0]) == target) or exe == target:
            pids.append(pid)
    except Exception:
        pass
for pid in pids:
    try:
        os.kill(pid, signal.SIGTERM)
    except Exception:
        pass
time.sleep(0.3)
PY
  fi
  rm -rf "$PREFIX/app" "$PREFIX/electron" "$PREFIX/deps"
  rm -f "$BIN_DIR/$SLUG" "$DATA_HOME/applications/$SLUG.desktop" \
        "$DATA_HOME/icons/hicolor/512x512/apps/$SLUG.png" \
        "$PREFIX/VERSION" "$PREFIX/BUILD_NUMBER" "$PREFIX/PORT_VERSION"
  rmdir "$PREFIX" 2>/dev/null || true
  echo "Removed Gambiarra Infinite from $PREFIX"
  echo "User data kept in $HOME/.config/ai.larpcode.desktop.dev"
  exit 0
fi

for tool in curl python3 sha256sum; do
  command -v "$tool" >/dev/null 2>&1 || { echo "Error: $tool is required." >&2; exit 1; }
done

ARCH="$(uname -m)"
if [ "$ARCH" != "x86_64" ]; then
  echo "Error: GambiarraInfinite Linux currently requires x86_64 (detected: $ARCH)." >&2
  exit 1
fi

echo "Checking latest release metadata..."
META="$(curl -fsSL -H "Cache-Control: no-store" "$FEED")"
CUR_VER=""
[ -f "$PREFIX/VERSION" ] && CUR_VER="$(tr -d '[:space:]' < "$PREFIX/VERSION" 2>/dev/null || true)"
CUR_BUILD=""
[ -f "$PREFIX/BUILD_NUMBER" ] && CUR_BUILD="$(tr -d '[:space:]' < "$PREFIX/BUILD_NUMBER" 2>/dev/null || true)"

eval "$(
  python3 - "$META" "$CUR_VER" "$CUR_BUILD" "$FEED" "$DEFAULT_FEED" <<'PY'
import json, re, shlex, sys
meta = json.loads(sys.argv[1])
cur_ver, cur_build_raw, feed, default_feed = sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
ver = str(meta.get("version") or "").strip()
build_raw = meta.get("build", 0)
build = int(build_raw) if str(build_raw).isdigit() else 0
cur_build = int(cur_build_raw) if str(cur_build_raw).isdigit() else 0
url = str(meta.get("url") or "").strip()
sha = str(meta.get("sha256") or "").strip().lower()
def parse_ver(v):
    return [int(x) if x.isdigit() else 0 for x in v.split("-", 1)[0].split("+", 1)[0].split(".")]
action = "install"
if cur_ver:
    a, b = parse_ver(ver), parse_ver(cur_ver)
    n = max(len(a), len(b))
    a += [0] * (n - len(a))
    b += [0] * (n - len(b))
    if a > b or (a == b and build > cur_build):
        action = "update"
    elif a < b or (a == b and cur_build > 0 and build < cur_build):
        action = "downgrade"
    else:
        action = "reinstall"
custom_feed = feed != default_feed
valid_url = bool(re.match(r"^https://", url) or (custom_feed and re.match(r"^http://(127\.0\.0\.1|localhost)(:\d+)?/", url)))
valid_sha = bool(re.fullmatch(r"[0-9a-f]{64}", sha))
print(f"REL_VER={shlex.quote(ver)}")
print(f"REL_BUILD={build}")
print(f"REL_URL={shlex.quote(url)}")
print(f"REL_SHA={shlex.quote(sha)}")
print(f"ACTION={shlex.quote(action)}")
print(f"VALID={1 if (ver and valid_url and valid_sha) else 0}")
PY
)"

if [ "$VALID" != 1 ]; then
  echo "Error: release feed returned invalid metadata or missing sha256." >&2
  exit 1
fi

if [ "$CHECK_ONLY" = 1 ]; then
  echo "App installed:   ${CUR_VER:-none}"
  echo "App latest:      $REL_VER"
  echo "Build installed: ${CUR_BUILD:-none}"
  echo "Build latest:    $REL_BUILD"
  echo "Action:          $ACTION"
  exit 0
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/gambiarra-netinstall.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT
RUN_PATH="$TMP_DIR/GambiarraInfinite-$REL_VER-linux-x64.run"

echo "Downloading GambiarraInfinite $REL_VER (build #$REL_BUILD)..."
curl -fL --progress-bar --connect-timeout 15 --speed-limit 1024 --speed-time 30 --retry 2 -o "$RUN_PATH" "$REL_URL"
echo "Verifying SHA-256..."
printf '%s  %s\n' "$REL_SHA" "$RUN_PATH" | sha256sum -c -
chmod 0755 "$RUN_PATH"

bash "$RUN_PATH" ${PASS_ARGS[@]+"${PASS_ARGS[@]}"}
