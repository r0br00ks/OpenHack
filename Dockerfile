# Self-hosted OpenHack: one image, two roles (docker/app.sh and docker/gateway.sh).
FROM oven/bun:1.4.5-slim@sha256:b780593f3e10918cbdaec3d5a08d52224b9198069a65eb47812085c2ec007643 AS build
WORKDIR /src
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile
COPY . .
RUN bun run build

# cp drops the file capability Caddy ships with; with it, the binary cannot start under cap_drop ALL.
FROM caddy:2@sha256:ba5419d52b77fc3e52d78418342ed27f009d9d36dbae790d12a5dfbbde1b4ab7 AS caddy
RUN cp /usr/bin/caddy /caddy

FROM oven/bun:1.4.5-slim@sha256:b780593f3e10918cbdaec3d5a08d52224b9198069a65eb47812085c2ec007643
ARG BWS_VERSION=1.0.0
ARG BWS_SHA256=9077fb7b336a62abc8194728fea8753afad8b0baa3a18723fc05fc02fdb53568
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git unzip \
 && curl -fsSL -o /tmp/bws.zip "https://github.com/bitwarden/sdk-sm/releases/download/bws-v${BWS_VERSION}/bws-x86_64-unknown-linux-gnu-${BWS_VERSION}.zip" \
 && echo "${BWS_SHA256}  /tmp/bws.zip" | sha256sum -c - \
 && unzip -q /tmp/bws.zip bws -d /usr/local/bin && chmod 755 /usr/local/bin/bws \
 && rm -f /tmp/bws.zip && apt-get purge -y unzip && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*
COPY --from=caddy /caddy /usr/local/bin/caddy
COPY --from=build /src/dist /app/dist
COPY docker /app/docker
# New named volumes take their ownership from these directories.
RUN useradd --uid 10050 --create-home openhack \
 && install -d -o openhack -g openhack -m 700 /data \
 && install -d -o openhack -g openhack -m 750 /run/openhack /projects
USER openhack
WORKDIR /projects
CMD ["bash", "/app/docker/app.sh"]
