# Build image for scripts/publish_local.sh. Keep the tool versions in step with
# .github/workflows/personal-release.yml.
FROM python:3.13-slim-trixie

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential ca-certificates ccache cmake git libexpat1-dev ninja-build zlib1g-dev \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir uv \
    && uv pip install --system -U https://github.com/pioarduino/platformio-core/archive/refs/tags/v6.1.19.zip \
    && uv pip install --system -U "littlefs-python>=0.16.0" "fatfs-ng>=0.1.14" "pyyaml>=6.0.2" \
        "rich-click>=1.8.6" "zopfli>=0.2.2" "intelhex>=2.3.0" "rich>=14.0.0" "urllib3<2" \
        "cryptography>=45.0.3" "certifi>=2025.8.3" "ecdsa>=0.19.1" "bitstring>=4.3.1" \
        "reedsolo>=1.5.3,<1.8" "esp-idf-size>=2.0.0" "esp-coredump>=1.14.0"

# Caches live in the /cache volume; the source is unpacked fresh into /work each time.
ENV PLATFORMIO_CORE_DIR=/cache/platformio \
    PLATFORMIO_BUILD_CACHE_DIR=/cache/objects \
    CCACHE_DIR=/cache/ccache

COPY build.sh /usr/local/bin/personal-build
WORKDIR /work
ENTRYPOINT ["bash", "/usr/local/bin/personal-build"]
