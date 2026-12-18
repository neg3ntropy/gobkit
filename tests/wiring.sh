# Browser <-> Autofirma wiring: pinned profile, trusted localhost CA, afirma:// launch, wss handshake.
set -u
P=$HOME/.mozilla/firefox/gobkit
echo "== 1. headless Firefox uses the pinned profile"
timeout 25 firefox-esr --headless --screenshot /tmp/s.png file:///usr/share/gobkit/index.html >/dev/null 2>&1
ls -d $HOME/.mozilla/firefox/*/ $HOME/.config/mozilla/firefox/*/ 2>/dev/null
certutil -L -d sql:$P | grep Autofirma
grep -o '"afirma":{[^}]*}' $P/handlers.json
echo "== 2. Autofirma websocket server, launched like the browser does"
Xvfb :99 >/dev/null 2>&1 & sleep 2
DISPLAY=:99 autofirma "afirma://websocket?ports=55555,55556,55557&v=4&idsession=gobkittest00000000000" >/tmp/af.log 2>&1 &
for i in $(seq 1 30); do ss -ltn | grep -q 5555 && break; sleep 1; done
ss -ltn | grep 5555 || { echo "NOT LISTENING"; tail -20 /tmp/af.log; }
echo "== 3. TLS from the browser's point of view (Firefox profile NSS DB)"
echo | openssl s_client -connect 127.0.0.1:55555 -showcerts 2>/dev/null | awk '/BEGIN CERT/,/END CERT/' > /tmp/chain.pem
csplit -s -z -f /tmp/c /tmp/chain.pem '/BEGIN CERT/' '{*}'
openssl x509 -in /tmp/c00 -noout -subject -issuer
openssl x509 -in /tmp/c00 -outform der -out /tmp/server.der
vfychain -d sql:$P -u 1 /tmp/server.der 2>&1 | tail -2
echo "== 4. WebSocket upgrade + echo"
printf 'GET / HTTP/1.1\r\nHost: 127.0.0.1:55555\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\nSec-WebSocket-Version: 13\r\n\r\n' | timeout 5 openssl s_client -quiet -connect 127.0.0.1:55555 2>/dev/null | head -3
echo "== 5. no localhost key in the image; per-user key in the home"
ls /usr/lib/Autofirma/*.pfx 2>/dev/null || echo "image: none"
ls $HOME/.afirma/Autofirma/
echo "== 6. a Firefox primary password does not break startup"
printf "\n" > /tmp/old; printf "secret\n" > /tmp/new
certutil -W -d sql:$P -f /tmp/old -@ /tmp/new </dev/null >/dev/null 2>&1
gobkit-init true </dev/null; echo "init exit: $?"
certutil -L -d sql:$P | grep Autofirma
