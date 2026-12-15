#!/bin/sh
# scripts/ci/release_pack.sh <tree> <version> <platform> <out dir>: packs an install of luna (`luna` or `luna.exe`,
# and `lib/`) twice, each as an archive (tar.gz, zip for Windows) that holds one directory, luna-<version>-<platform>/:
#   <out dir>/luna-<version>-<platform>.tar.gz           the default: all a user needs, without lib/luna/host
#   <out dir>/luna-<version>-<platform>-selfhost.tar.gz  the same plus lib/luna/host (the backend luna is linked with:
#                                                        only building luna itself reads it)
# <platform> is <os>-<arch>: linux-amd64, macos-arm64, windows-amd64... The bytes depend only on the tree and the
# commit: sorted names, no owners, the commit's time, no gzip name.
set -eu
tree="$1"; version="$2"; platform="$3"; out="$4"
name="luna-$version-$platform"
case "$platform" in
    windows-*) exe=luna.exe ;;
    *) exe=luna ;;
esac
stage="$(mktemp -d)"
mkdir -p "$stage/$name" "$out"
out="$(cd "$out" && pwd)"
cp -a "$tree/." "$stage/$name/"
cp LICENSE "$stage/$name/LICENSE"
for entry in "$stage/$name"/*; do echo "release_pack: $(basename "$entry")"; done
[ -f "$stage/$name/$exe" ] && [ -d "$stage/$name/lib/luna" ] || { echo "release_pack: $tree is not an install of luna" >&2; exit 1; }
[ -d "$stage/$name/lib/luna/host" ] || { echo "release_pack: $tree has no lib/luna/host (the selfhost archive holds it)" >&2; exit 1; }
[ -d "$stage/$name/lib/luna/docs" ] || { echo "release_pack: $tree has no lib/luna/docs (luna --tour serves it: luna task tour)" >&2; exit 1; }
mtime="$(git log -1 --format=%cI)"

# pack <archive name>: the stage's directory as <out>/<archive name>.tar.gz (.zip for Windows)
pack() {
    archive="$1"
    case "$platform" in
        windows-*)
            # (an archive without links, as checked: zip -9, names sorted, one time for every entry, no extra attributes.
            # The Linux targets' kernel headers have pairs of names that differ only in case (xt_DSCP.h and xt_dscp.h):
            # a case-insensitive disk keeps one, and unzip, Expand-Archive and Explorer stop to ask about the other, so
            # the archive holds only the one an extraction in byte order would leave, the last)
            command -v zip >/dev/null 2>&1 || { sudo apt-get update -qq && sudo apt-get install -y --no-install-recommends zip; }
            find "$stage/$name" -exec touch -h -d "$mtime" {} +
            rm -f "$out/$archive.zip"
            (cd "$stage" && find "$name" | LC_ALL=C sort | awk '{ a[NR] = $0; last[tolower($0)] = NR } END { for (i = 1; i <= NR; i++) if (last[tolower(a[i])] == i) print a[i]; else print "release_pack: dropped " a[i] " (the same name in another case follows)" > "/dev/stderr" }' | TZ=UTC zip -X -9 -q "$out/$archive.zip" -@)
            ls -l "$out/$archive.zip"
            ;;
        *)
            tar -C "$stage" --sort=name --owner=0 --group=0 --numeric-owner --mtime="$mtime" -cf - "$name" | gzip -n -6 > "$out/$archive.tar.gz"
            ls -l "$out/$archive.tar.gz"
            ;;
    esac
}

pack "$name-selfhost"
rm -rf "$stage/$name/lib/luna/host"
pack "$name"
rm -rf "$stage"
