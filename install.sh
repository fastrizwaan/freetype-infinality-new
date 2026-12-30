#!/usr/bin/env bash
# ./install.sh            build if needed, install the 'infinality' command and a
#                         private copy of the library in ~/.local (no root)
# ./install.sh --system   additionally replace the system's freetype (asks for root)
# ./install.sh --remove   undo everything
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
LIB=$HOME/.local/lib/infinality
BIN=$HOME/.local/bin/infinality
arch=$(uname -m)

# On ostree systems look at the deployment that boots next, not the running one
next() { rpm-ostree status --json | python3 -c '
import json, sys
d = json.load(sys.stdin)["deployments"][0]
if sys.argv[1] == "patched": found = "freetype" in json.dumps(d.get("base-local-replacements", []))
else: found = any(p.startswith("freetype-devel") for k in ("requested-packages", "requested-local-packages") for p in d.get(k, []))
sys.exit(not found)' "$1"; }
has_devel() {
  if command -v rpm-ostree >/dev/null; then next devel
  else rpm -q "freetype-devel.$arch" >/dev/null 2>&1; fi
}
is_patched() {
  if command -v rpm-ostree >/dev/null; then next patched
  else [[ $(rpm -q --qf '%{RELEASE} ' "freetype.$arch") == *.inf1* ]]; fi
}

if [[ ${1:-} == --remove ]]; then
  if [[ -x $BIN ]]; then
    mapfile -t apps < <(grep -ls "LD_LIBRARY_PATH=$LIB" "$HOME"/.local/share/flatpak/overrides/* 2>/dev/null | xargs -r -n1 basename)
    [[ ${#apps[@]} -eq 0 ]] || "$BIN" flatpak off "${apps[@]}"
    "$BIN" off
  fi
  if is_patched; then
    if command -v rpm-ostree >/dev/null; then
      args=(); has_devel && args=(--uninstall=freetype-devel --install=freetype-devel)
      sudo rpm-ostree override reset freetype "${args[@]}"
      echo "Reboot to finish."
    else sudo dnf -y distro-sync 'freetype*'; fi
  fi
  rm -f "$LIB"/libfreetype.so.6* "$BIN"; rmdir "$LIB" 2>/dev/null || true
  exit
fi

ver=$(rpm -q --qf '%{VERSION}' "freetype.$arch")
shopt -s nullglob
main=(rpms/freetype-"$ver"-*.inf1*."$arch".rpm)
[[ ${#main[@]} -eq 1 ]] || { ./build.sh; main=(rpms/freetype-"$ver"-*.inf1*."$arch".rpm); }
devel=(rpms/freetype-devel-"$ver"-*.inf1*."$arch".rpm)

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
rpm2cpio "${main[0]}" | (cd "$tmp" && cpio -idm --quiet)
mkdir -p "$LIB" "$(dirname "$BIN")"
so=$(readlink "$tmp"/usr/lib64/libfreetype.so.6)
rm -f "$LIB"/libfreetype.so.6*
install -m755 "$tmp/usr/lib64/$so" "$LIB/$so"; ln -s "$so" "$LIB/libfreetype.so.6"
install -m755 infinality "$BIN"
echo "Installed $BIN and $LIB."

if [[ ${1:-} == --system ]]; then
  if command -v rpm-ostree >/dev/null; then
    # freetype-devel needs exactly the same version, so swap both at once
    args=("./${main[0]}")
    has_devel && args+=(--uninstall=freetype-devel --install="./${devel[0]}")
    sudo rpm-ostree override replace "${args[@]}"
    echo "Now run '~/.local/bin/infinality style linux' (or macos) and reboot."
  else
    pk=("./${main[0]}"); has_devel && pk+=("./${devel[0]}")
    sudo dnf -y install "${pk[@]}"
    echo "Now run '~/.local/bin/infinality style linux' (or macos) and log in again."
  fi
else
  echo "Try it:   see README.md, or: infinality try infinality COMMAND"
  echo "For all programs: ./install.sh --system"
fi
