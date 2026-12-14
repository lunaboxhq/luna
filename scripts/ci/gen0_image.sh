#!/bin/sh
# Builds gen 0's image the way scripts/lib/docker.lua does (same tag, same
# build arguments) but with docker's output visible, so a failure of `apk` shows
# in the CI log. `luna task gen0 -- --docker` then finds the image built.
set -eu
cd "$(dirname "$0")/../.."
lock=scripts/alpine.lock
branch="$(awk '$1 == "branch" { print $2 }' "$lock" | sed 's/^v//')"
tag="$(awk '$1 == "llvm-tag" { print $2 }' "$lock")"
packages="$(awk '$1 == "gen0" { printf "%s%s=%s", sep, $2, $3; sep = " " }' "$lock")"
docker build --progress=plain -t "luna-gen0:$tag" \
    --build-arg "ALPINE_BRANCH=$branch" --build-arg "PACKAGES=$packages" scripts/gen0
