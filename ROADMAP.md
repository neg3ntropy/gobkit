# Roadmap

**v1 goal:** a resident of Spain with Docker on Linux can install gobkit in one
command, keep it up to date without thinking about it, and use it with any
common Spanish certificate: a software certificate (FNMT, ACCV…) or the DNIe.

## Now: MVP (v0.1)

Works and is tested by hand with a real ACCV certificate: logging in to sites
and signing on VALIDe. FNMT request flow wired up but not yet tried end to end.
Built locally from source; amd64 only.

## To v1

Roughly in order: each step makes the next one easier.

### 1. Licensing

- [ ] A license for gobkit itself.
- [ ] Third parties, checked: Autofirma is GPL-2.0+ / EUPL-1.1, so it can be
  redistributed. **Configurador FNMT is not:** its EULA grants no right to
  sublicense and says to download it from FNMT's site. A published image must
  not contain it. Options: download it on first use (pinned hash, the user
  accepts the EULA), or only include it in locally built images.

### 2. CI

- [ ] GitHub Actions: build and run `tests/run.sh` on every push and pull
  request.

### 3. Published image

- [ ] Choose the UID at run time instead of build time (`docker run --user`,
  with an entrypoint that copes with a UID that has no passwd entry), so one
  image works for everyone.
- [ ] Publish to `ghcr.io` from CI. Tags: `latest`, date, and the Autofirma
  version. Signed provenance.
- [ ] The launcher pulls instead of building; `gobkit build` stays for
  development.
- [ ] One-line install of the launcher (e.g. into `~/.local/bin`).

### 4. Keeping up to date

Firefox ESR gets security fixes every few weeks, through Debian. An old image
is an old browser.

- [ ] Rebuild and publish weekly, and whenever Debian updates `firefox-esr`.
- [x] `gobkit update`: a fresh local rebuild.
- [ ] With a published image, `gobkit update` pulls instead. Warn at start when
  the image is older than ~30 days.
- [ ] Watch upstream downloads: a scheduled job checks the Autofirma and
  Configurador pages for new versions and opens a pull request updating the URL
  and SHA-256. Tests decide whether it merges.
- [ ] Disable Autofirma's own update check: updates come with the image.

### 5. DNIe and smart cards

The DNIe carries its certificates on the chip, so it needs a card reader and a
path from the container to it.

- [ ] Use the host's `pcscd` through its socket (`/run/pcscd`); check that the
  host and container pcsc-lite versions talk to each other.
- [ ] Firefox: load the OpenSC PKCS#11 module via policies (`SecurityDevices`).
- [ ] Autofirma: DNIe through its built-in JMulticard driver, and other cards
  through PKCS#11. Test both.
- [ ] Tests with a virtual card (e.g. `vsmartcard`), then a real DNIe 3.0/4.0
  by hand. **Needs a contributor with a DNIe and a reader.**
- [ ] Optional, after: generating an FNMT certificate onto a card (the
  Configurador supports PKCS#11).

### 6. Certificates beyond FNMT

- [ ] README and start page: importing an existing `.p12` (ACCV, FNMT backup,
  Camerfirma…), and which providers are known to work.
- [ ] Maybe `gobkit import file.p12` and `gobkit backup`.

### 7. Hosts

- [ ] Podman, rootless (`--userns=keep-id`).
- [ ] Tested on GNOME, KDE and a wlroots compositor. Wayland-only sessions
  still need Xwayland: Autofirma is a Java (X11) app.
- [ ] arm64: blocked, the Configurador is amd64 only. Possible without it.

### 8. Documentation

- [ ] Spanish README: most users will look for it in Spanish.
- [ ] Sites known to work (login / sign), filled in from reports: AEAT, Seguridad
  Social, DGT, Carpeta Ciudadana, Registro Electrónico General, Mercurio (TIE
  renewal)…
- [ ] Security notes: what the container can and can't see. Notably, access to
  the X server lets any X client read the keyboard and screen of the others.
- [ ] Issue template asking for the site, the step, and the log.

## Not planned for v1

- macOS and Windows (they have official Autofirma installers).
- Chrome / Chromium.
- Remote use (noVNC), or a container without a display.
- A command-line signing service.
