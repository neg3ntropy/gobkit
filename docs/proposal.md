# gobkit — MVP proposal

Status: **MVP built** (2026-12-17). See the README. Findings from building it:
- Java 21 (trixie's) works; 17 isn't in trixie.
- Firefox policies import the Autofirma CA but don't trust it, so `gobkit-init`
  trusts it with `certutil`.
- Profile pinned to `~/.mozilla/firefox` so Autofirma finds it.
- Firefox's sandbox falls back to seccomp-only in Docker.
- The localhost key is generated at build. Fine because the image stays local.

## Goal

`gobkit` opens a Firefox window running in a container, already set up for
Spanish government websites. With it you can:

1. **Get** a certificate (FNMT software certificate, persona física).
2. **Log in** with it on sedes electrónicas.
3. **Sign** with Autofirma.

Nothing is installed on the host except Docker.

## Why the browser goes in the container

- Logging in with a certificate is done by the **browser**, so the certificate
  has to be in the browser's certificate store.
- On a website, signing works by opening an `afirma://` link. That starts
  Autofirma, which listens on `wss://127.0.0.1` on **random ports**
  (49152–65535). Autofirma's install also makes the browser trust its local
  certificate.

So a container with only Autofirma would need host networking and changes to the
host browser. Putting Firefox and Autofirma in the same container keeps all of
that inside the container.

## Scope

**In:** Firefox ESR, Autofirma 1.9, and Configurador FNMT-RCM (generates the keys
when you request an FNMT certificate). The profile persists in one host folder.
Windows show through X11 (Xwayland on Hyprland). One launcher script.

**Out (later, if needed):** DNIe/smart cards, Podman, command-line signing, noVNC
or remote mode, publishing the image, CI.

## Design

```
Dockerfile        debian:trixie-slim
                  + firefox-esr, a full Java runtime, libnss3-tools, fonts
                  + Autofirma 1.9   (official zip → .deb, SHA-256 pinned)
                  + Configurador FNMT-RCM 5.1.3 (official .deb, SHA-256 pinned)
                  + Firefox policies.json: trust Autofirma's localhost CA,
                    open afirma:// (and the Configurador's scheme) without asking
gobkit            ~20-line shell script: build the image if missing, then docker run
docs/proposal.md
```

**Downloads (both checked today: HTTP 200):**
- Autofirma 1.9 Debian:
  `https://firmaelectronica.gob.es/content/dam/firmaelectronica/descargas-software/autofirma19/Autofirma_Linux_Debian.zip`
  (67 MB)
- Configurador FNMT-RCM:
  `https://descargas.cert.fnmt.es/Linux/configuradorfnmt-5.1.3_amd64.deb` (52 MB)

**Run:**

```
docker run --rm \
  --user $(id -u):$(id -g) \
  -e DISPLAY -v /tmp/.X11-unix:/tmp/.X11-unix \
  -v ~/.local/share/gobkit:/home/gob \
  -v ~/Downloads:/home/gob/Downloads \
  gobkit [url]
```

- **The profile persists** (`~/.local/share/gobkit`). This is a hard requirement:
  FNMT generates the key in the browser profile at request time, and the
  certificate is later downloaded into **that same profile**. If the profile is
  lost between the two steps, the request is lost too.
- **Back up the certificate** as a `.p12` right after downloading it (Firefox →
  Settings → Certificates → Backup), and keep the backup outside the gobkit
  folder.
- **The localhost TLS key is created at image build** by Autofirma's package
  install. That's fine because the image is only built locally, never published.
  If we ever publish it, the key must move to first run.

## How we check it works (no certificate needed)

1. `gobkit` opens Firefox, and the window is usable on Hyprland.
2. On VALIDe (`valide.redsara.es`), "Realizar firma" opens Autofirma's
   certificate dialog (empty for now). This proves the `afirma://` link and the
   localhost connection work.
3. With a throwaway self-signed `.p12` made with `openssl`, imported into
   Firefox: sign a PDF with Autofirma. VALIDe will reject the certificate but
   accept the signature format.
4. On the FNMT "solicitar certificado" page, the Configurador launches.

Then the real thing:
1. Request the FNMT certificate in gobkit.
2. Verify your identity (in person at an accreditation office, or by video
   where FNMT offers it).
3. Download the certificate in gobkit.
4. Log in to a sede with it.

## Risks to check while building

- **Java:** the manual recommends 17. Trixie ships 21 by default. Try 21 first;
  fall back to Temurin 17.
- **Firefox sandbox inside Docker:** it may need a seccomp tweak. Don't just
  turn the sandbox off.
- **How the Configurador is launched from the browser:** its URL scheme, and
  whether it also needs a localhost certificate. Find out from its `.deb`.
- **Where Autofirma puts its localhost CA,** so `policies.json` can point at it.
  Inspect the `.deb`'s postinst.
