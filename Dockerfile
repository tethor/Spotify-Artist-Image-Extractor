# Pocapay Spotify Extractor — single Blood binary, no Node/Chrome.
FROM debian:bookworm-slim AS build

ARG BLOOD_VERSION=0.0.23

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    clang \
    lld \
    binutils \
    libc6-dev \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh \
    | sh -s -- --root /opt/blood --version "${BLOOD_VERSION}"

ENV PATH="/opt/blood/bin:${PATH}"
ENV BLOOD_CC="clang"

WORKDIR /app

COPY package.blood package.lock ./
RUN blood pkg fetch

COPY *.blood ./
COPY public ./public
RUN blood build pocapay_spotify.main.main -o /app/pocapay-spotify

FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=build /app/pocapay-spotify /app/pocapay-spotify
COPY --from=build /app/public /app/public

ENV PORT=3000
ENV PUBLIC_DIR=/app/public

EXPOSE 3000

CMD ["/app/pocapay-spotify"]
