# Signing with a throwaway self-signed certificate, Autofirma reading the Firefox store, Configurador start.
set -u
P=$HOME/.mozilla/firefox/gobkit
cd /tmp
echo "== throwaway self-signed certificate"
openssl req -x509 -newkey rsa:2048 -nodes -keyout k.pem -out c.pem -days 2 -subj "/CN=GOBKIT PRUEBA/C=ES" \
  -addext keyUsage=critical,digitalSignature,nonRepudiation 2>/dev/null
openssl pkcs12 -export -inkey k.pem -in c.pem -name prueba -out t.p12 -passout pass:test
echo "hola gobkit" > doc.txt
echo "== CLI sign from a .p12 (XAdES, CAdES)"
autofirmacl sign -i doc.txt -o doc.xsig -format xades -store pkcs12:/tmp/t.p12 -password test -alias prueba 2>&1 | tail -2
autofirmacl sign -i doc.txt -o doc.csig -format cades -store pkcs12:/tmp/t.p12 -password test -alias prueba 2>&1 | tail -2
ls -la doc.xsig doc.csig 2>&1; grep -c "ds:SignatureValue" doc.xsig
echo "== import into the Firefox profile, then Autofirma's 'mozilla' store must see it"
pk12util -i t.p12 -d sql:$P -W test
autofirmacl listaliases -store mozilla 2>&1 | grep -v -E "^(INFO|WARN|[A-Z][a-z]{2} [0-9]+, )" | tail -5
echo "== Configurador FNMT starts"
Xvfb :99 >/dev/null 2>&1 & sleep 2
DISPLAY=:99 timeout 15 configuradorfnmt >/tmp/cfg.log 2>&1; echo "exit $? (124 = still running after 15s = OK)"; tail -5 /tmp/cfg.log
echo "== with a primary password (set by Firefox's NSS), Autofirma still opens the store"
printf "\n" > old; printf "secret\n" > new
certutil -W -d sql:$P -f old -@ new </dev/null >/dev/null 2>&1
autofirmacl listaliases -store mozilla -password secret 2>&1 | grep -x prueba || echo "FAIL: Autofirma cannot open the store"
autofirmacl sign -i doc.txt -o doc2.xsig -format xades -store mozilla -password secret -alias prueba 2>&1 | grep correctamente || echo "FAIL: sign"
echo "== non-ASCII primary password"
printf "contraseña€\n" > new2; certutil -W -d sql:$P -f new -@ new2 </dev/null >/dev/null 2>&1
autofirmacl listaliases -store mozilla -password 'contraseña€' 2>&1 | grep -x prueba || echo "non-ASCII: Autofirma cannot open the store"
