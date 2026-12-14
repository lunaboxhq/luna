#!/bin/sh
# scripts/gen0/compile_unit.sh '<n>|<defines>|<includes>|<flags>|<file>': one C file of luna (called by frontend.sh
# through xargs, which gives it cc and objs in the environment).
set -eu
IFS='|' read -r n defines includes flags file <<EOT
$1
EOT
args=""
for d in $defines; do args="$args -D$d"; done
for i in $includes; do args="$args -I$i"; done
# shellcheck disable=SC2086
"$cc" -std=gnu11 -O2 -DNDEBUG -fvisibility=hidden $args $flags -c "$file" -o "$objs/$n.o"
