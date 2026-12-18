#!/bin/sh
# Smoke tests, no real certificate or display needed (uses Xvfb in a test image).
#   tests/run.sh      after ./gobkit build
set -eu
cd "$(dirname "$(readlink -f "$0")")"
docker build -q -t gobkit-test . >/dev/null
for t in wiring sign; do
  home=$(mktemp -d)
  echo "######## $t"
  docker run --rm -v "$home:/home/gob" -v "$PWD/$t.sh:/t.sh:ro" \
    --shm-size=2g --cap-drop=ALL --security-opt=no-new-privileges \
    gobkit-test sh /t.sh 2>&1 | grep -v -E "^(INFO|WARNING|SEVERE|[A-Z][a-z]{2} [0-9]+, [0-9]{4})|Sandbox|GFX|^\*\*\*"
  rm -rf "$home"
done
echo "######## lifecycle (on the host)"
sh ./lifecycle.sh
