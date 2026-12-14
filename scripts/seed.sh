#!/bin/sh
# scripts/seed.sh: the seed of scripts/seed.lock for this machine, downloaded, checked by sha256 and unpacked into
# build/seed/ (the same tree, and the same stamp, as `luna task seed`). It is for the one place where no luna exists
# yet (a CI runner, a bare machine); anyone with a luna release runs `luna task seed`. POSIX shell, curl (or wget),
# sha256sum and tar, nothing else. Prints the path of the seed's luna.
set -eu
cd "$(dirname "$0")/.."
case "$(uname -m)" in
    x86_64 | amd64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    riscv64) arch=rv64 ;;
    *) echo "seed.sh: no seed for $(uname -m)" >&2; exit 1 ;;
esac
line="$(awk -v a="$arch" '$1 == a { print $2, $3 }' scripts/seed.lock)"
[ -n "$line" ] || { echo "seed.sh: scripts/seed.lock has no seed for $arch" >&2; exit 1; }
url="${line% *}"
sha="${line#* }"
dir=build/seed
if [ -x "$dir/luna" ] && [ "$(cat "$dir/seed.stamp" 2>/dev/null)" = "$sha" ]; then
    echo "$dir/luna"
    exit 0
fi
file=".downloads/seed/$(basename "$url")"
mkdir -p .downloads/seed
if [ ! -f "$file" ] || [ "$(sha256sum "$file" | cut -d' ' -f1)" != "$sha" ]; then
    echo "seed.sh: downloading $url" >&2
    n=0
    until { curl -fsSL --retry 3 -o "$file.part" "$url" 2>/dev/null || wget -q -O "$file.part" "$url"; }; do
        n=$((n + 1))
        [ "$n" -lt 3 ] || { echo "seed.sh: the download failed" >&2; exit 1; }
        sleep 5
    done
    mv "$file.part" "$file"
fi
got="$(sha256sum "$file" | cut -d' ' -f1)"
[ "$got" = "$sha" ] || { echo "seed.sh: sha256 $got, but the lock says $sha" >&2; exit 1; }
rm -rf "$dir"
mkdir -p "$dir"
tar -xzf "$file" -C "$dir" --strip-components=1
[ -x "$dir/luna" ] || { echo "seed.sh: the seed holds no luna" >&2; exit 1; }
printf '%s\n' "$sha" > "$dir/seed.stamp"
echo "$dir/luna"
