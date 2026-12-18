# gobkit

Firefox + Autofirma + Configurador FNMT in a Docker container, for Spanish
government websites: get an FNMT certificate, log in with it, sign.
Needs only Docker and an X11 display (Xwayland is enough).

```sh
./gobkit              # open the browser (first run builds the image)
./gobkit autofirma    # Autofirma alone, to sign local files
./gobkit shell        # shell in the container
./gobkit build        # rebuild, e.g. for Firefox updates
tests/run.sh          # smoke tests (no display or certificate needed)
```

**Your data** is in `~/.local/share/gobkit`: the browser profile, your
certificates, and any pending FNMT request. Don't delete it. `~/Downloads` is
shared with the container.

## Getting the FNMT certificate

1. Request it online in gobkit. The code arrives by email. Remember the password
   you set.
2. Take the code and your ID to an accreditation office.
3. About an hour later, download it in gobkit. It must be the same data folder
   as step 1.
4. Back it up right away as a `.p12` (Firefox → Settings → Certificates → Backup).

## Notes

- Autofirma's localhost TLS key is generated per user on first run, in
  `~/.local/share/gobkit/.afirma`. The image contains no keys.
- Set a Firefox primary password (Settings → Privacy & Security) so your
  certificate's key is encrypted on disk. Use **only plain ASCII characters**
  (no ñ, á, €…): Autofirma can't unlock the store otherwise and reports "No se
  han encontrado certificados válidos en el almacén".
- Downloads are pinned by SHA-256. A new upstream version means updating the
  `Dockerfile`.
- Only one browser instance at a time.
- No DNIe / smart card support yet.
- Design and findings: [docs/proposal.md](docs/proposal.md).
