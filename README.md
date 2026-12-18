# gobkit

A browser for Spanish e-government sites, in a container: Firefox with
Autofirma and Configurador FNMT, already wired together. Get a certificate,
log in to sedes electrónicas with it, and sign documents. Nothing is installed
on the host except Docker.

Needs Linux, Docker and an X11 display (Xwayland is enough). amd64 only.

```sh
git clone https://github.com/neg3ntropy/gobkit && cd gobkit
./gobkit              # open the browser (the first run builds the image)
```

```sh
./gobkit [url]        # open the browser, optionally at a URL
./gobkit autofirma    # Autofirma alone, to sign local files
./gobkit update       # rebuild from scratch: latest Firefox and security fixes
./gobkit shell        # shell in the container
./gobkit build        # rebuild using Docker's cache (development)
tests/run.sh          # smoke tests (no display or certificate needed)
```

Run `./gobkit update` every few weeks: the image is your browser, and it only
gets security fixes when rebuilt.

**Your data** is in `~/.local/share/gobkit` (set `GOBKIT_HOME` to change it):
the browser profile, your certificates and private keys, and any pending FNMT
request. Don't delete it. `~/Downloads` is shared with the container.

## Getting a certificate

**From FNMT** (persona física, software certificate). The start page links each
step:

1. Request it online in gobkit. The code arrives by email. Remember the
   password you set.
2. Take the code and your DNI/NIE to an accreditation office.
3. About an hour later, download it in gobkit, with the same data folder as
   step 1.

**Already have a `.p12`** (from ACCV or another provider, or a backup)? Import
it: Firefox → Settings → Privacy & Security → View Certificates → Your
Certificates → Import.

Then:

- **Back it up** as a `.p12` (same screen → Backup) and keep the file outside
  the gobkit folder.
- **Set a Firefox primary password** (Settings → Privacy & Security) so your
  private key is encrypted on disk. Use **only plain ASCII characters** (no ñ,
  á, €…): Autofirma can't unlock the store otherwise and reports "No se han
  encontrado certificados válidos en el almacén".
- **Check it:** sign on [VALIDe](https://valide.redsara.es/valide/firmar/ejecutar.html)
  ("Realizar firma"), then check the result with "Validar firma".

Tested with an ACCV software certificate: logging in and signing work. The FNMT
request flow is wired up but not yet tried end to end. No DNIe or smart cards
yet.

## Notes

- Autofirma's localhost TLS key is generated per user on first run, in
  `~/.local/share/gobkit/.afirma`. The image contains no keys.
- The image is only ever built on your machine, from the official downloads of
  Autofirma and Configurador FNMT, pinned by SHA-256. There's no published
  image: the Configurador's license doesn't allow redistributing it.
- Only one browser window at a time.
- How it works, and what we learned: [docs/design.md](docs/design.md).
- What's next: [ROADMAP.md](ROADMAP.md).

## License

gobkit is [GPL-3.0-or-later](LICENSE). Autofirma (GPL-2.0+ / EUPL-1.1) and
Configurador FNMT (FNMT-RCM's own license) are downloaded at build time from
their official sites and keep their own licenses.
