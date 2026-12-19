# syntax=docker/dockerfile:1

# Builds the NEXARYX website, and serves it with nginx (as non-root, on port 8080)
# Run from the repo root, which is the build context:
#   docker build -f docker/Dockerfile -t personal-security-checklist .
#   docker run -p 8080:8080 personal-security-checklist

# Build the static site. The output is identical for every platform, so this stage
# runs natively on the build machine, and is shared by all target architectures
FROM --platform=$BUILDPLATFORM node:24.22.3-alpine@sha256:116b800c3754b440ee0aa3ed2f20f5bf3d99a554bfd9adeea09ea8017f6e85f5 AS build
WORKDIR /app/web

# Install dependencies first, so that layer is reused until the lockfile changes
COPY web/package.json web/yarn.lock ./
RUN --mount=type=cache,target=/usr/local/share/.cache/yarn,sharing=locked \
    yarn install --frozen-lockfile --non-interactive --ignore-scripts

# Keep these paths in sync with the build context allowlist in .dockerignore.
COPY personal-security-checklist.yml /app/
COPY articles /app/articles
COPY web/tsconfig.json web/vite.config.mts web/postcss.config.js ./
COPY web/adapters/static adapters/static
COPY web/public public
COPY web/src src

FROM build AS studio-build
COPY web/admin admin
RUN yarn build.client && yarn build.preview && node admin/build-visual.mjs --write
# Only install the dependencies used by the renderer and admin server.
RUN --mount=type=cache,target=/usr/local/share/.cache/yarn,sharing=locked \
    mkdir /runtime && cp yarn.lock /runtime/ && \
    node -e "const p=require('./package.json'), d={...p.dependencies,...p.devDependencies}; require('fs').writeFileSync('/runtime/package.json', JSON.stringify({dependencies:Object.fromEntries(['sharp','js-yaml','marked','undici','otpauth','qrcode'].map(k=>[k,d[k]]))}))" && \
    cd /runtime && yarn install --production --frozen-lockfile --non-interactive --ignore-scripts

FROM alpine:3.24 AS studio
RUN apk --no-cache upgrade && apk --no-cache add libstdc++ && \
    addgroup -g 1000 node && adduser -D -u 1000 -G node node && mkdir /data && chown node:node /data
WORKDIR /app/web
COPY --from=studio-build /usr/local/bin/node /usr/local/bin/node
COPY --from=studio-build /runtime/node_modules node_modules
COPY --from=studio-build /app/web/dist dist
COPY --from=studio-build /app/web/server server
COPY personal-security-checklist.yml /app/
COPY articles /app/articles
COPY web/src/data/articles.json web/src/data/checklist.ar.json web/src/data/markdown.mjs web/src/data/tone.mjs src/data/
COPY web/admin/*.mjs admin/
COPY docker/health.mjs health.mjs
ENV NEXARYX_CONTAINER=1 NEXARYX_PREBUILT=1 NEXARYX_DATA=/data PORT=8080
USER node
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=5s --start-period=15s --retries=3 CMD ["node","health.mjs"]
CMD ["node","admin/server.mjs"]

FROM build AS static
ARG SITE_ORIGIN
RUN yarn build.ssg

# Serve the site with nginx. This stage only copies files in (no RUN), so it needs
# no emulation when building for other architectures
FROM nginxinc/nginx-unprivileged:1.31.7-alpine-slim@sha256:a8cb0f33d51fa107c96fd2bd3a71aaf564ec131e9d2bdf8700944f0ed8b170d7

LABEL org.opencontainers.image.title="NEXARYX" \
      org.opencontainers.image.description="The NEXARYX website: Interactive checklists for protecting your digital security and privacy" \
      org.opencontainers.image.url="https://github.com/omairalattab503-web/personal-security-checklist-omair" \
      org.opencontainers.image.source="https://github.com/omairalattab503-web/personal-security-checklist-omair" \
      org.opencontainers.image.licenses="MIT AND CC-BY-4.0"

ENV NGINX_ENTRYPOINT_QUIET_LOGS=1

COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=static /app/web/dist /usr/share/nginx/html

# Files stay owned by root, so the server can read the site but not modify it
USER 101
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --start-interval=2s --retries=3 \
  CMD ["wget", "-q", "--spider", "http://127.0.0.1:8080/healthz"]
