FROM debian:trixie-slim

# Match the host user so files in the mounted home keep your ownership.
ARG UID=1000
ARG GID=1000

ARG AUTOFIRMA_URL=https://firmaelectronica.gob.es/content/dam/firmaelectronica/descargas-software/autofirma19/Autofirma_Linux_Debian.zip
ARG AUTOFIRMA_SHA256=c29c251f2ee9f00dfc87f9582677dbd436a83565986ab0417ff065ceae716798
ARG CONFIGURADOR_URL=https://descargas.cert.fnmt.es/Linux/configuradorfnmt-5.1.3_amd64.deb
ARG CONFIGURADOR_SHA256=a0ce95ab14750c9a92d2afff240bae5dc49b800696fac333ada00e78bf972b84

# MOZ_LEGACY_PROFILES: use the profile in profiles.ini, not a per-install one.
# LIBGL_ALWAYS_SOFTWARE: the container has no host GPU driver; without this, Mesa
# tries the host GPU through Xwayland (e.g. NVIDIA -> nouveau) and Firefox hangs at start.
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    MOZ_LEGACY_PROFILES=1 \
    LIBGL_ALWAYS_SOFTWARE=1 \
    NO_AT_BRIDGE=1

# Firefox goes in first: both packages' install scripts look for its pref folder.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      firefox-esr openjdk-21-jre libnss3-tools ca-certificates openssl \
      libpcsclite1 fonts-dejavu-core fonts-liberation xdg-utils curl unzip \
 && rm -rf /var/lib/apt/lists/*

# Autofirma and Configurador FNMT. Autofirma's install script generates a localhost
# CA + TLS key: we delete them, gobkit-init generates a per-user one on first run.
RUN set -eux; cd /tmp \
 && curl -fsSLo autofirma.zip "$AUTOFIRMA_URL" \
 && echo "$AUTOFIRMA_SHA256  autofirma.zip" | sha256sum -c - \
 && unzip -q autofirma.zip \
 && curl -fsSLo configuradorfnmt.deb "$CONFIGURADOR_URL" \
 && echo "$CONFIGURADOR_SHA256  configuradorfnmt.deb" | sha256sum -c - \
 && apt-get update \
 && apt-get install -y --no-install-recommends ./autofirma_*.deb ./configuradorfnmt.deb \
 && rm -rf /var/lib/apt/lists/* /tmp/* /root/.afirma /root/.kde /var/tmp/* \
 && rm /usr/lib/Autofirma/autofirma.pfx /usr/lib/Autofirma/Autofirma_ROOT.cer /usr/lib/Autofirma/uninstall.sh \
 && rm -r /usr/share/ca-certificates/Autofirma /usr/local/share/ca-certificates/Autofirma_ROOT.crt \
 && update-ca-certificates --fresh >/dev/null \
 && chmod -R u=rwX,go=rX /usr/lib/Autofirma

# One NSS for everything: Firefox ESR bundles a newer NSS than Debian's, and once
# Firefox sets a primary password, Debian's NSS can't unlock the key DB
# (SEC_ERROR_BAD_PASSWORD). Autofirma searches .../nss before the system NSS, so
# point that at Firefox's libraries, and let certutil & co. use them too.
RUN d=/usr/lib/x86_64-linux-gnu/nss && mkdir -p "$d" \
 && for l in libnss3 libnssutil3 libsoftokn3 libfreeblpriv3 libmozsqlite3 libsmime3 libssl3; do \
      ln -s "/usr/lib/firefox-esr/$l.so" "$d/"; done \
 && for l in libnspr4 libplc4 libplds4; do ln -s "/usr/lib/x86_64-linux-gnu/$l.so" "$d/"; done
ENV LD_LIBRARY_PATH=/usr/lib/firefox-esr

COPY rootfs/ /

# Firefox policies: open afirma:// and fnmtcr:// without asking, local start page.
# (In Debian, /usr/lib/firefox-esr/distribution is a symlink, so copy through it.)
RUN d=$(readlink -f /usr/lib/firefox-esr/distribution) && mkdir -p "$d" \
 && cp /usr/share/gobkit/policies.json "$d/policies.json"

RUN groupadd -g "$GID" gob && useradd -m -u "$UID" -g "$GID" -s /bin/bash gob
USER gob
WORKDIR /home/gob

# Lets `gobkit clean` find leftover images of earlier builds.
LABEL org.opencontainers.image.source=https://github.com/neg3ntropy/gobkit

ENTRYPOINT ["gobkit-init"]
CMD ["firefox-esr"]
