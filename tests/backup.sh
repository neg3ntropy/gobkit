#!/bin/sh
# gobkit backup / restore round trip. Runs on the host (the launcher does),
# with throwaway data folders; needs the gobkit and gobkit-test images.
set -eu
GOBKIT=$(readlink -f "$(dirname "$0")/../gobkit")
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir "$T/old" "$T/new"

c() { # run a command in a container on the old data folder
  docker run --rm -v "$T/old:/home/gob" gobkit-test sh -c "$1" 2>&1 | grep -v -E "^(INFO|WARNING)"
}
fail() { echo "FAIL: $*"; exit 1; }

echo "== a profile with a throwaway certificate, and things to leave out"
c 'cd /tmp && openssl req -x509 -newkey rsa:2048 -nodes -subj "/CN=prueba" -keyout k -out c 2>/dev/null \
   && openssl pkcs12 -export -inkey k -in c -name prueba -passout pass:x -out p.p12 \
   && pk12util -i p.p12 -d sql:$HOME/.mozilla/firefox/gobkit -W x >/dev/null && echo imported'
mkdir -p "$T/old/.cache/junk" "$T/old/Downloads"

echo "== backup, no primary password: warns"
cd "$T"
GOBKIT_HOME="$T/old" "$GOBKIT" backup b1.tar.gz 2>&1 | grep -E "^(Saved|WARNING)" | sed "s|$T|<tmp>|"
[ "$(stat -c %a b1.tar.gz)" = 600 ] && echo "mode 600"
tar -tzf b1.tar.gz | grep -E "^\./(\.cache|Downloads)" && fail "caches or Downloads in the backup"
tar -tzf b1.tar.gz | grep -qx ./.mozilla/firefox/gobkit/key4.db && echo "has key4.db"
GOBKIT_HOME="$T/old" "$GOBKIT" backup b1.tar.gz 2>&1 && fail "overwrote an existing backup"

echo "== backup, primary password set: says encrypted"
c 'printf "secret\n" >/tmp/n; printf "\n" >/tmp/o; certutil -W -d sql:$HOME/.mozilla/firefox/gobkit -@ /tmp/n -f /tmp/o </dev/null'
GOBKIT_HOME="$T/old" "$GOBKIT" backup b2.tar.gz 2>&1 | grep -E "^(encrypted|WARNING|Your)"

echo "== restore"
GOBKIT_HOME="$T/old" "$GOBKIT" restore b2.tar.gz 2>&1 | head -1 | sed "s|$T|<tmp>|"
echo nope | gzip > bad.tar.gz
GOBKIT_HOME="$T/new" "$GOBKIT" restore bad.tar.gz 2>&1 | sed "s|$T|<tmp>|"
GOBKIT_HOME="$T/new" "$GOBKIT" restore b2.tar.gz | sed "s|$T|<tmp>|"
diff -r -x .cache -x Downloads "$T/old" "$T/new" && echo "same files"
docker run --rm -v "$T/new:/home/gob" gobkit-test sh -c \
  'certutil -L -d sql:$HOME/.mozilla/firefox/gobkit | grep -E "prueba|Autofirma"'
