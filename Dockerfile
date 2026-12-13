# syntax=docker/dockerfile:1.7
FROM scratch AS node-distribution
ADD --checksum=sha256:6c172a9ab6718f7b801fb5a7bd486af2ee5e32758086a04b84fcce2aa77095e6 https://nodejs.org/dist/v24.22.1/node-v24.22.1-linux-x64.tar.xz /node.tar.xz

FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS builder
ARG TARGETARCH
RUN test "$TARGETARCH" = amd64 \
    && apt-get --error-on=any update \
    && apt-get install -y --no-install-recommends ca-certificates libstdc++6 xz-utils \
    && rm -rf /var/lib/apt/lists/*
RUN --mount=type=bind,from=node-distribution,source=/node.tar.xz,target=/tmp/node.tar.xz,readonly \
    tar -xJf /tmp/node.tar.xz --directory /usr/local --strip-components=1 \
    && test "$(node --version)" = v24.22.1
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# Shared signed Ubuntu and Nginx layers used by Marty Application and Website.
FROM ghcr.io/elevenid/marty-ui-oss/ui-runtime-base@sha256:bc712587c44297c1420e65e71ca6c38d18a08cf850123323b1e7769658ef4aef
ARG DOCS_SOURCE_SHA=unknown
LABEL org.opencontainers.image.source="https://github.com/ElevenID/marty-docs" \
      org.opencontainers.image.revision="${DOCS_SOURCE_SHA}"

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html
