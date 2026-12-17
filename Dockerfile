FROM debian:trixie-slim

# Match the host user so files in the mounted home keep your ownership.
ARG UID=1000
ARG GID=1000

ARG AUTOFIRMA_URL=https://firmaelectronica.gob.es/content/dam/firmaelectronica/descargas-software/autofirma19/Autofirma_Linux_Debian.zip
ARG AUTOFIRMA_SHA256=c29c251f2ee9f00dfc87f9582677dbd436a83565986ab0417ff065ceae716798
ARG CONFIGURADOR_URL=https://descargas.cert.fnmt.es/Linux/configuradorfnmt-5.1.3_amd64.deb
ARG CONFIGURADOR_SHA256=a0ce95ab14750c9a92d2afff240bae5dc49b800696fac333ada00e78bf972b84

# MOZ_LEGACY_PROFILES: use the profile in profiles.ini, not a per-install one.
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    MOZ_LEGACY_PROFILES=1 \
    NO_AT_BRIDGE=1

# Firefox goes in first: both packages' install scripts look for its pref folder.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      firefox-esr openjdk-21-jre libnss3-tools ca-certificates openssl \
      libpcsclite1 fonts-dejavu-core fonts-liberation xdg-utils curl unzip \
 && rm -rf /var/lib/apt/lists/*

# Autofirma (its install script generates the localhost CA + TLS key) and Configurador FNMT.
RUN set -eux; cd /tmp \
 && curl -fsSLo autofirma.zip "$AUTOFIRMA_URL" \
 && echo "$AUTOFIRMA_SHA256  autofirma.zip" | sha256sum -c - \
 && unzip -q autofirma.zip \
 && curl -fsSLo configuradorfnmt.deb "$CONFIGURADOR_URL" \
 && echo "$CONFIGURADOR_SHA256  configuradorfnmt.deb" | sha256sum -c - \
 && apt-get update \
 && apt-get install -y --no-install-recommends ./autofirma_*.deb ./configuradorfnmt.deb \
 && rm -rf /var/lib/apt/lists/* /tmp/* /root/.afirma /root/.kde \
 && test -s /usr/lib/Autofirma/Autofirma_ROOT.cer \
 && test -s /usr/lib/Autofirma/autofirma.pfx \
 && chmod -R u=rwX,go=rX /usr/lib/Autofirma \
 && rm /usr/lib/Autofirma/uninstall.sh

COPY rootfs/ /

# Firefox policies: open afirma:// and fnmtcr:// without asking, local start page.
# (In Debian, /usr/lib/firefox-esr/distribution is a symlink, so copy through it.)
RUN d=$(readlink -f /usr/lib/firefox-esr/distribution) && mkdir -p "$d" \
 && cp /usr/share/gobkit/policies.json "$d/policies.json"

RUN groupadd -g "$GID" gob && useradd -m -u "$UID" -g "$GID" -s /bin/bash gob
USER gob
WORKDIR /home/gob

ENTRYPOINT ["gobkit-init"]
CMD ["firefox-esr"]
