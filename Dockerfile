FROM nvidia/cuda:13.3.0-runtime-ubuntu26.04

ARG BETELGEUSE_TAG=unknown

LABEL org.opencontainers.image.title="betelguese-docker" \
      org.opencontainers.image.description="Betelgeuse prebuilt runtime for NVIDIA SM86" \
      org.opencontainers.image.version="${BETELGEUSE_TAG}" \
      org.opencontainers.image.source="https://github.com/Betelgeuse-AI/Betelgeuse"

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        libgomp1 \
        liburing2 \
        python3 \
    && rm -rf /var/lib/apt/lists/*

COPY dist/betelgeuse.tar.gz dist/archive.sha256 /tmp/

RUN set -eux; \
    cd /tmp; \
    sha256sum -c archive.sha256; \
    mkdir -p /opt/betelgeuse /data; \
    tar -xzf betelgeuse.tar.gz -C /opt/betelgeuse; \
    if [ ! -x /opt/betelgeuse/bin/bel-server ]; then \
        top="$(find /opt/betelgeuse -mindepth 1 -maxdepth 1 -type d | head -n1)"; \
        test -n "$top" && test -x "$top/bin/bel-server"; \
        cp -a "$top"/. /opt/betelgeuse/; \
        rm -rf "$top"; \
    fi; \
    chmod +x /opt/betelgeuse/bin/betelgeuse; \
    chmod +x /opt/betelgeuse/run || true; \
    test -x /opt/betelgeuse/bin/bel-server; \
    test -x /opt/betelgeuse/bin/bel-cli; \
    rm -f /tmp/betelgeuse.tar.gz /tmp/archive.sha256

COPY fix-cli.py /tmp/fix-cli.py
RUN python3 /tmp/fix-cli.py /opt/betelgeuse/bin/betelgeuse "${BETELGEUSE_TAG}" \
    && rm -f /tmp/fix-cli.py

ENV BETELGEUSE_HOME=/opt/betelgeuse \
    XDG_DATA_HOME=/data \
    LD_LIBRARY_PATH=/opt/betelgeuse/bin:${LD_LIBRARY_PATH}

WORKDIR /data
EXPOSE 8080

HEALTHCHECK --interval=15s --timeout=5s --start-period=120s --retries=5 \
    CMD curl -fsS http://127.0.0.1:8080/health || exit 1

ENTRYPOINT ["/opt/betelgeuse/bin/betelgeuse"]
CMD ["serve", "inkling-2-mini", "--host", "0.0.0.0", "--port", "8080"]
