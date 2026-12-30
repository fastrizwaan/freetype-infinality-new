#!/usr/bin/env bash
# Build Fedora's own freetype package with the Infinality and Clearstem
# patches, inside a container.  Nothing on the system is changed.
# Result: ./rpms/*.rpm
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

command -v podman >/dev/null || { echo "podman is required" >&2; exit 1; }
. /etc/os-release
[[ ${ID:-} == fedora ]] || { echo "This builds Fedora packages; elsewhere, apply patches/*.patch with -p1." >&2; exit 1; }

nvr=$(rpm -q --qf '%{VERSION} %{RELEASE}\n' "freetype.$(uname -m)" | head -1)
ver=${nvr% *}
rel=${nvr#* }
rel=${rel/.inf1/}                       # already patched: rebuild from the original
srpm=freetype-$ver-$rel.src.rpm
img=localhost/infinality-build:f$VERSION_ID

if ! podman image exists "$img"; then
  echo "==> Preparing the build container (first time only, a few minutes)"
  podman build -q -t "$img" - >/dev/null <<EOF
FROM registry.fedoraproject.org/fedora:$VERSION_ID
RUN dnf -y -q install --setopt=install_weak_deps=False rpm-build gcc make patch cpio xz \
    libX11-devel libpng-devel zlib-devel bzip2-devel brotli-devel harfbuzz-devel && dnf clean all
EOF
fi

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$work/top"/{SOURCES,SPECS,BUILD,RPMS,SRPMS} rpms

echo "==> Fetching $srpm"
curl -fsSL --connect-timeout 10 --retry 2 -o "$work/$srpm" \
  "https://kojipkgs.fedoraproject.org/packages/freetype/$ver/$rel/src/$srpm"
rpm -K --nosignature "$work/$srpm" >/dev/null
rpm -D "_topdir $work/top" -i "$work/$srpm" 2>/dev/null
cp patches/*.patch "$work/top/SOURCES/"

python3 - "$work/top/SPECS/freetype.spec" <<'EOF'
import re, sys
p = sys.argv[1]; s = open(p).read()
def once(pattern, repl):
    global s
    s, n = re.subn(pattern, repl, s, count=1, flags=re.M)
    if n != 1: sys.exit("spec file has an unexpected layout: " + pattern)
once(r'^(Release:\s*[^%\s]+)', r'\1.inf1')
last = [m.end() for m in re.finditer(r'^Patch\d+:.*$', s, re.M)][-1]
s = s[:last] + "\n\nPatch9001: 0001-infinality.patch\nPatch9002: 0002-clearstem.patch\nPatch9003: 0003-darken-with-color-flag.patch" + s[last:]
once(r'^%build\b', "%patch 9001 -p1\n%patch 9002 -p1\n%patch 9003 -p1\n\n%build")
open(p, 'w').write(s)
EOF

echo "==> Building"
podman run --rm --network=none --security-opt label=disable -v "$work/top:/top" "$img" \
  rpmbuild -D '_topdir /top' -D 'debug_package %{nil}' --without ftinspect -bb /top/SPECS/freetype.spec \
  >"$work/log" 2>&1 || { tail -40 "$work/log" >&2; exit 1; }

rm -f rpms/freetype-*.rpm
find "$work/top/RPMS" -name '*.rpm' ! -name '*demos*' -exec cp {} rpms/ \;
echo "==> Done:"; ls -1 rpms/
