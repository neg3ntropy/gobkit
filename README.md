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

The whole lifecycle:

```sh
./gobkit [url]        # use: open the browser, optionally at a URL
./gobkit autofirma    # use: Autofirma alone, to sign local files
./gobkit update       # update: rebuild with the latest Firefox and security fixes
./gobkit backup       # back up your data to gobkit-backup-<date>.tar.gz
./gobkit restore FILE # restore a backup, e.g. on a new machine
./gobkit delete       # delete your data (offers a backup first)
./gobkit clean        # remove gobkit's Docker images (your data stays)
```

Run `./gobkit update` every few weeks: the image is your browser, and it only
gets security fixes when rebuilt.

To uninstall: `./gobkit delete`, `./gobkit clean`, then delete this folder.
Docker's build cache may still hold a few GB of gobkit's layers;
`docker builder prune` frees it (it's shared by all your Docker projects).

For development: `./gobkit shell` (a shell in the container), `./gobkit build`
(rebuild using Docker's cache), `tests/run.sh` (smoke tests, no display or
certificate needed).

## Where your files are

gobkit runs in a throwaway container: each time you close it, everything is
gone except two folders on your machine.

| On your machine | In gobkit | What's there |
|---|---|---|
| `~/.local/share/gobkit/` | your home, `/home/gob` | **Everything gobkit keeps.** Don't delete it. |
| `├ .mozilla/firefox/gobkit/` | | Firefox profile: **your certificates and private keys** (`cert9.db`, `key4.db`), bookmarks, history, settings. |
| `├ .fnmt/` | | Configurador FNMT: **the private key of a pending FNMT request**, until you download the certificate. |
| `├ .afirma/` | | Autofirma: settings, log, its localhost key. |
| `└ Downloads/` | | Empty: just where `~/Downloads` is mounted. |
| `~/Downloads/` | `~/Downloads` | Your downloads. **Save signed documents here.** |

- To change the data folder, set `GOBKIT_HOME`. To start over from scratch,
  use `./gobkit delete`: it offers a backup first, since the folder holds your
  keys.
- Files saved elsewhere in gobkit's home end up in the data folder, mixed with
  the profile. Files saved outside the home (e.g. `/tmp`) are lost when
  gobkit closes.
- To copy it to another machine, use `./gobkit backup` (below), not a plain
  copy while gobkit is open.
- The rest is not your data: the Docker image `gobkit` (~1.7 GB, rebuilt by
  `./gobkit update`) and this repository.

## Backups and moving to a new machine

There are two kinds of backup. Keep both somewhere safe, outside the data
folder: either one lets someone use your certificate.

- **Your certificate, as a `.p12`** (Firefox → Settings → Privacy & Security →
  View Certificates → Your Certificates → Backup). Protected by the password
  you choose there. It works anywhere: any browser, any computer, Autofirma
  on its own.
- **Everything gobkit keeps**, with `./gobkit backup [file]`: certificates and
  keys, a pending FNMT request, bookmarks, settings. Close gobkit first. The
  file is only readable by you, and the keys from your Firefox profile in it
  are encrypted with your primary password; it warns you if you haven't set
  one.

To move to a new machine: install gobkit there, copy the backup over, and run
`./gobkit restore FILE` before using gobkit there (it refuses to overwrite
existing data). Then start gobkit and log in with your primary password as
usual.

A pending FNMT request (requested, not yet downloaded) only survives the move
through `./gobkit backup`: its key is not in Firefox yet.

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

- **Back it up** as a `.p12` (same screen → Backup), see
  [Backups](#backups-and-moving-to-a-new-machine).
- **Set a Firefox primary password** (Settings → Privacy & Security) so your
  private key is encrypted on disk. Use **only plain ASCII characters** (no ñ,
  á, €…): Autofirma can't unlock the store otherwise and reports "No se han
  encontrado certificados válidos en el almacén".
- **Check it:** sign on [VALIDe](https://valide.redsara.es/valide/firmar/ejecutar.html)
  ("Realizar firma"), then check the result with "Validar firma".

Used for real with an ACCV software certificate: logging in, signing, and
submitting an official application to a government sede. The FNMT request flow
is wired up but not yet tried end to end. No DNIe or smart cards yet.

## Notes

- The image contains no keys: Autofirma's localhost TLS key is generated on
  first run, in the data folder.
- The image is only ever built on your machine, from the official downloads of
  Autofirma and Configurador FNMT, pinned by SHA-256. There's no published
  image: the Configurador's license doesn't allow redistributing it.
- Only one browser window at a time.
- How it works, and what we learned: [docs/design.md](docs/design.md).
- What's next: [ROADMAP.md](ROADMAP.md). First up is CI
  ([#1](https://github.com/neg3ntropy/gobkit/issues/1)), before we take more
  contributions.

## License

gobkit is [GPL-3.0-or-later](LICENSE). Autofirma (GPL-2.0+ / EUPL-1.1) and
Configurador FNMT (FNMT-RCM's own license) are downloaded at build time from
their official sites and keep their own licenses.
