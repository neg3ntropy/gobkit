# gobkit: how it works

Background for contributors: the moving parts, and the non-obvious things we
learned getting them to work together. For plans, see the [roadmap](../ROADMAP.md).

## The problem

Spanish e-government sites use certificates in two ways:

- **Logging in** is TLS client-certificate authentication, done by the
  **browser**. The certificate must be in the browser's store.
- **Signing** is done by **Autofirma**. The page (autoscript.js) opens an
  `afirma://websocket?ports=…` link. Autofirma then listens on
  `wss://127.0.0.1` on three random ports (49152–65535), and the page talks to
  it there. Autofirma's localhost TLS certificate is issued by its own
  "Autofirma ROOT" CA, which the browser must trust. Autofirma signs with the
  certificates in the **browser's** store (Firefox's NSS database).

Getting an FNMT certificate adds a third program: **Configurador FNMT**
(`fnmtcr://` links). It generates the key and later installs the issued
certificate into the browser profile.

So browser, Autofirma and Configurador share a certificate store, a localhost
network and a CA. Putting them all in one container keeps that wiring off the
host: the host only needs Docker and an X server.

## Pieces

| File | Role |
|---|---|
| `Dockerfile` | Debian trixie, Firefox ESR, OpenJDK 21, Autofirma 1.9 and Configurador FNMT 5.1.3 (official downloads, SHA-256 pinned). |
| `rootfs/usr/local/bin/gobkit-init` | Entrypoint, on every start: per-user Autofirma CA, pinned Firefox profile, CA trust. |
| `rootfs/usr/share/gobkit/policies.json` | Firefox policies: `afirma://` and `fnmtcr://` open without asking; local start page. |
| `rootfs/usr/share/gobkit/index.html` | Start page: getting a certificate, checks, common sites. |
| `gobkit` | Launcher: build if needed, `docker run` with X11, the data folder and `~/Downloads`. |
| `tests/` | Smoke tests on Xvfb with a throwaway certificate. |

The container's home (`/home/gob`) is the host's `~/.local/share/gobkit`. It
holds the Firefox profile (with the user's private keys), Autofirma's CA and
key, and any pending FNMT request. FNMT requires the request and the download
to happen in the same profile, so this folder must persist.

## Things we learned

Each of these cost a debugging session. Keep them in mind when changing
versions.

- **Profile location.** Recent Firefox puts profiles under `~/.config/mozilla`,
  but Autofirma reads `~/.mozilla/firefox/profiles.ini`. `gobkit-init` writes a
  `profiles.ini` pointing to `~/.mozilla/firefox/gobkit`, and
  `MOZ_LEGACY_PROFILES=1` makes Firefox use it instead of a per-install
  profile.
- **CA trust.** Firefox's `Certificates.Install` policy imports a CA without
  trust flags (`,,`), which is useless here. `gobkit-init` adds it with
  `certutil -t "C,,"`, and only when it's missing or different: once the user
  sets a primary password, writing to the store from a script fails.
- **Per-user localhost key.** Autofirma's package install generates
  `autofirma.pfx` (password `654321`) and the CA next to its jar. The image
  deletes them; `gobkit-init` runs `autofirmaConfigurador.jar` once into
  `~/.afirma/Autofirma`, where Autofirma also looks. So the image has no keys
  and the key survives rebuilds.
- **One NSS.** Firefox ESR bundles a newer NSS than Debian's. After Firefox
  sets a primary password, Debian's NSS can't unlock the key database and
  reports a bad password even when it is right. Autofirma then says "No se han
  encontrado certificados válidos en el almacén". The image points
  `/usr/lib/x86_64-linux-gnu/nss` (Autofirma searches it first) at Firefox's
  libraries, and `LD_LIBRARY_PATH` does the same for `certutil` and Java.
  (`AFIRMA_NSS_HOME_ENV` didn't help.)
- **Non-ASCII primary passwords** don't work with Autofirma, even with the
  right NSS. Documented, not fixed.
- **GPU.** The container has no host GPU driver. Without
  `LIBGL_ALWAYS_SOFTWARE=1`, Mesa tries the host GPU through Xwayland (NVIDIA →
  nouveau) and Firefox hangs on start.
- **Sandbox.** Firefox's sandbox can't create user namespaces in Docker and
  falls back to seccomp only. The container runs with all capabilities dropped
  and `no-new-privileges`.
- **One instance.** Firefox has no D-Bus remoting in the container, so a second
  `firefox-esr` shows "already running". The launcher refuses to start twice.
- **Java.** Autofirma's manual recommends Java 17, which trixie doesn't ship.
  Java 21 works. The Configurador bundles its own JRE.
- **Configurador update check** fails because its CA list lacks FNMT's own
  "AC SERVIDORES SEGUROS TIPO2 G2R". Harmless.
- **Other providers.** ACCV certificates (root "ACCV ROOT RSA EIDAS 2023",
  missing from Debian and Java's stores) import as `.p12` and work for login
  and signing without extra CAs.

## Tests

`tests/run.sh` builds a test image (gobkit + Xvfb) and runs, with a fresh home
each time:

- `wiring.sh`: profile and CA trust, the `afirma://` handler, Autofirma
  listening on the requested port, the TLS chain verified against the profile,
  a WebSocket upgrade, no key in the image, and init surviving a primary
  password.
- `sign.sh`: a throwaway `.p12` signs XAdES and CAdES; Autofirma lists it from
  the Firefox store, with and without a primary password set by Firefox's NSS;
  a non-ASCII password fails as documented; the Configurador starts.

Not covered: real sites, real certificates, the display. Check those by hand
from the start page.
