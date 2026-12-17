# Test image: gobkit + a virtual display (Xvfb) and ss.
FROM gobkit
USER root
RUN apt-get update && apt-get install -y --no-install-recommends xvfb iproute2 && rm -rf /var/lib/apt/lists/*
USER gob
