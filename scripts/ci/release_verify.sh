#!/bin/sh
# scripts/ci/release_verify.sh <assets dir> <version> <name> <platform> <sha> <extract dir> [build]: checks the
# release's archives of <platform> (linux-amd64, macos-arm64, windows-amd64...) against SHA256SUMS. The default
# archive is unpacked in <extract dir> and used from another directory, as a person who downloaded it would: it
# holds no lib/luna/host, `luna version` says exactly what the release is, a program runs (and with `build`, is
# built and runs), and `luna --tour` serves a page. The `-selfhost` archive's sum is checked and it must hold
# lib/luna/host. Runs on Linux, macOS and Windows (Git's bash).
set -eu
assets="$1"; version="$2"; name="$3"; platform="$4"; sha="$5"; dest="$6"; build="${7:-}"
case "$platform" in
    windows-*) ext=zip exe=luna.exe out=hello.exe ;;
    *) ext=tar.gz exe=luna out=hello ;;
esac
archive="luna-$version-$platform.$ext"
selfhost="luna-$version-$platform-selfhost.$ext"
here="$(cd "$(dirname "$0")" && pwd)"
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum -c -"; else sum="shasum -a 256 -c -"; fi
(cd "$assets" && grep " $archive\$" SHA256SUMS | $sum)
(cd "$assets" && grep " $selfhost\$" SHA256SUMS | $sum)
# the selfhost archive: the host bundle is in it (the listing only: it is the seed path's, not run here)
if [ "$ext" = zip ]; then
    if command -v unzip >/dev/null 2>&1; then
        unzip -Z1 "$assets/$selfhost" > "$dest.list"
    else
        powershell -NoProfile -Command "Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::OpenRead('$(cygpath -w "$assets/$selfhost")').Entries | ForEach-Object { \$_.FullName }" > "$dest.list"
    fi
else
    tar -tzf "$assets/$selfhost" > "$dest.list"
fi
grep -q "/lib/luna/host/" "$dest.list" || { echo "release_verify: $selfhost has no lib/luna/host" >&2; exit 1; }
grep -q "/lib/luna/docs/" "$dest.list" || { echo "release_verify: $selfhost has no lib/luna/docs" >&2; exit 1; }
rm -f "$dest.list"
echo "release_verify: $selfhost has the host bundle"
mkdir -p "$dest"
if [ "$ext" = zip ]; then
    if command -v unzip >/dev/null 2>&1; then
        unzip -q "$assets/$archive" -d "$dest"
    else
        powershell -NoProfile -Command "Expand-Archive -LiteralPath '$(cygpath -w "$assets/$archive")' -DestinationPath '$(cygpath -w "$dest")'"
    fi
else
    tar -C "$dest" -xzf "$assets/$archive"
fi
luna="$dest/luna-$version-$platform/$exe"
[ -f "$luna" ] || { echo "release_verify: $archive has no $exe" >&2; exit 1; }
# the default archive has no host bundle (only building luna itself reads it), and it has the documentation
[ ! -e "$dest/luna-$version-$platform/lib/luna/host" ] || { echo "release_verify: $archive holds lib/luna/host" >&2; exit 1; }
[ -d "$dest/luna-$version-$platform/lib/luna/docs" ] || { echo "release_verify: $archive has no lib/luna/docs" >&2; exit 1; }
work="$(mktemp -d)"
cd "$work"
want="luna $version${name:+ $name} ($(echo "$sha" | cut -c1-7))"
got="$("$luna" version | tr -d '\r')"
echo "luna version: $got"
[ "$got" = "$want" ] || { echo "release_verify: wanted '$want'" >&2; exit 1; }
"$luna" version --verbose
"$luna" version --verbose | tr -d '\r' | grep -Eq '^channel: +-$' || { echo "release_verify: the channel is not empty" >&2; exit 1; }
printf 'print("hello from " .. _VERSION)\n' > hello.lua
[ "$("$luna" run hello.lua | tr -d '\r')" = "hello from Lua 5.1" ]
if [ -n "$build" ]; then
    "$luna" build hello.lua -o "$out"
    [ "$(./"$out" | tr -d '\r')" = "hello from Lua 5.1" ]
fi
# luna --tour serves the documentation of the archive (E0719 when it is not there)
cp "$here/tour_check.lua" tour_check.lua
"$luna" run tour_check.lua
echo "release_verify: $archive ok"
