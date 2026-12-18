# Roadmap

**v1 goal:** a resident of Spain with Docker on Linux can install gobkit in one
command, keep it up to date without thinking about it, and use it with any
common Spanish certificate: a software certificate (FNMT, ACCV…) or the DNIe.

## Now: v0.2

We're in the 0.x phase: it works, but expect changes.

- **MVP (v0.1):** used for real, end to end, with an ACCV software
  certificate: logging in to sedes, signing, and submitting an official
  application to a government sede. The FNMT request flow is wired up but not
  yet tried end to end. Built locally from source; amd64 only.
- **Data lifecycle (v0.2):** `update`, `backup`, `restore`, `delete`, `clean`.

## To v1

Roughly in order: each step makes the next one easier.

gobkit is **build-only**: everyone builds the image on their own machine,
which downloads Autofirma and Configurador FNMT from the official sites. We
don't publish an image, because Configurador FNMT's EULA forbids
redistribution: it grants no right to sublicense and says to download it from
FNMT's site. (Autofirma, GPL-2.0+ / EUPL-1.1, would be fine.)

### 1. Licensing

- [x] gobkit is GPL-3.0-or-later.

### 2. CI: next, before accepting more contributions

Tracked in [#1](https://github.com/neg3ntropy/gobkit/issues/1).

- [ ] Tests that fail when something breaks: today two of them only print
  results for a person to read.
- [ ] GitHub Actions: build and run `tests/run.sh` on every push and pull
  request.
- [ ] The same, weekly. The Autofirma download URL only names the minor
  version (`autofirma19/`), so a patch release changes the file under the same
  URL, which breaks the pinned SHA-256 and every build. This
  catches it before users do.
- [ ] `main` requires the check.

### 3. Install and updates

Firefox ESR gets security fixes every few weeks, through Debian. An old image
is an old browser.

- [x] `gobkit update`: a fresh rebuild (`--pull --no-cache`).
- [x] The rest of the lifecycle: `gobkit backup`, `restore` (e.g. to move to
  a new machine), `delete` and `clean`.
- [ ] One-line install: clone the repo and link the launcher into
  `~/.local/bin`.
- [ ] `gobkit update` also updates gobkit itself (`git pull`), so new pins and
  fixes arrive with it.
- [ ] Warn at start when the image is older than ~30 days.
- [ ] Watch upstream: a scheduled job checks the Autofirma and Configurador
  download pages and opens a pull request updating the URL and SHA-256. Tests
  decide whether it merges.
- [ ] Disable Autofirma's own update check: updates come with the image.

### 4. DNIe and smart cards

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

### 5. Certificates beyond FNMT

- [x] README and start page: importing an existing `.p12` (ACCV, FNMT backup,
  Camerfirma…).
- [ ] Which providers are known to work, from reports. So far: ACCV.
- [ ] Maybe `gobkit import file.p12`.

### 6. Hosts

- [ ] Podman, rootless (`--userns=keep-id`).
- [ ] Tested on GNOME, KDE and a wlroots compositor. Wayland-only sessions
  still need Xwayland: Autofirma is a Java (X11) app.
- [ ] arm64: blocked, the Configurador is amd64 only. Possible without it.

### 7. Documentation

- [ ] Spanish README: most users will look for it in Spanish.
- [ ] Sites known to work (login / sign), filled in from reports: AEAT, Seguridad
  Social, DGT, Carpeta Ciudadana, Registro Electrónico General, Mercurio (TIE
  renewal)…
- [ ] Security notes: what the container can and can't see. Notably, access to
  the X server lets any X client read the keyboard and screen of the others.
- [ ] Issue template asking for the site, the step, and the log.

## Not planned for v1

- A published image (see above), unless the Configurador's license changes or
  it can be left out.
- macOS and Windows (they have official Autofirma installers).
- Chrome / Chromium.
- Remote use (noVNC), or a container without a display.
- A command-line signing service.
