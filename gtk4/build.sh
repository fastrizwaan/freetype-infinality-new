#!/usr/bin/env bash
# build.sh [rgb|clearstem]
# Build a private GTK 4 from the source of the installed Fedora package:
#   rgb        LCD text, into ./lib (default)
#   clearstem  Clearstem's text gamma, into ./lib-clearstem
# Nothing on the system is changed.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
case ${1:-rgb} in
  rgb) patch=gtk4-lcd-text.patch; out=lib ;;
  clearstem) patch=clearstem.patch; out=lib-clearstem ;;
  *) echo "Usage: build.sh [rgb|clearstem]" >&2; exit 1 ;;
esac
. /etc/os-release
read -r ver rel < <(rpm -q --qf '%{VERSION} %{RELEASE}\n' "gtk4.$(uname -m)")
img=localhost/gtk-build:latest
if ! podman image exists "$img"; then
  echo "==> Preparing the build container (first time only, large download)"
  podman build -q -t "$img" - >/dev/null <<EOF
FROM registry.fedoraproject.org/fedora:$VERSION_ID
RUN dnf -y -q install --setopt=install_weak_deps=False dnf-plugins-core gcc gcc-c++ meson ninja-build && dnf -y -q builddep gtk4 && dnf clean all
EOF
fi
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
echo "==> Fetching gtk4-$ver-$rel"
curl -fsSL --connect-timeout 10 --retry 2 -o "$work/s.rpm" \
  "https://kojipkgs.fedoraproject.org/packages/gtk4/$ver/$rel/src/gtk4-$ver-$rel.src.rpm"
rpm -K --nosignature "$work/s.rpm" >/dev/null
(cd "$work" && rpm2cpio s.rpm | cpio -idm --quiet && tar xf "gtk-$ver.tar.xz")
grep -q '^Patch' "$work/gtk4.spec" && echo "Note: Fedora's own patches for this version are not applied."
patch -d "$work/gtk-$ver" -p1 -s < "$patch"
echo "==> Building (several minutes)"
cat > "$work/b.sh" <<EOF
cd /w
export CFLAGS='-O2 -g0 -std=c11 -fno-strict-aliasing -DG_DISABLE_CAST_CHECKS -DG_DISABLE_ASSERT'
meson setup bld gtk-$ver --prefix=/usr --libdir=lib64 --buildtype=plain -Dbroadway-backend=true \
  -Dsysprof=enabled -Dtracker=enabled -Dcolord=enabled -Ddocumentation=false -Dman-pages=false \
  -Dbuild-testsuite=false -Dbuild-tests=false -Dbuild-examples=false -Dbuild-demos=false -Dintrospection=disabled
ninja -j6 -C bld \$(cd bld && ninja -t targets all | sed -n 's|^\(gtk/libgtk-4\.so\.1\.[0-9.]*\): .*|\1|p' | head -1)
EOF
nice podman run --rm --network=none --security-opt label=disable -v "$work:/w" "$img" bash -e /w/b.sh \
  >"$work/log" 2>&1 || { tail -30 "$work/log" >&2; exit 1; }
rm -rf "$out"; mkdir "$out"
cp "$(find "$work/bld/gtk" -maxdepth 1 -type f -name 'libgtk-4.so.1.*' ! -name '*.symbols')" "$out/libgtk-4.so.1"
echo "$ver-$rel" > "$out/version"
echo "==> Done"
