# ---- frontend build (runs on the build platform, output is arch-neutral) ----
FROM --platform=$BUILDPLATFORM node:26-alpine AS frontend
WORKDIR /frontend
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY frontend/ ./
ARG VERSION=dev
ENV POOL_VERSION=$VERSION
# vite outDir is ../server/app/static (relative to /frontend)
RUN mkdir -p /server/app/static && npm run build

# uv only exports the lockfile during the build and never ends up in the final
# image. A named stage (not an inline --mount image) so Dependabot bumps it.
FROM ghcr.io/astral-sh/uv:0.13.13 AS uv

# ---- runtime ----------------------------------------------------------------
FROM python:3.15-slim AS runtime
ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    POOL_DATA_DIR=/data \
    POOL_PORT=8080

WORKDIR /app
# Installed straight from server/uv.lock (fully pinned, transitive dependencies
# included) with --require-hashes, so a tampered package fails the build.
COPY server/pyproject.toml server/uv.lock ./
RUN --mount=from=uv,source=/uv,target=/bin/uv \
    uv export --frozen --no-dev --no-emit-project --output-file /tmp/requirements.txt \
 && pip install --no-cache-dir --require-hashes -r /tmp/requirements.txt \
 && rm /tmp/requirements.txt

COPY server/app ./app
COPY --from=frontend /server/app/static ./app/static
COPY shared/logic-spec.md ./shared/logic-spec.md

ARG VERSION=dev
ENV POOL_VERSION=$VERSION
LABEL org.opencontainers.image.version="${VERSION}"

# /data holds the SQLite DB and backups. The image defaults to root so the
# Home Assistant Supervisor data mount works out of the box; for standalone
# deployments you can drop privileges with `user:` in docker-compose (see
# deploy/docker-compose.example.yml).
VOLUME /data
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s \
  CMD python -c "import urllib.request,os;urllib.request.urlopen(f'http://127.0.0.1:{os.environ.get(\"POOL_PORT\",\"8080\")}/healthz')" || exit 1

CMD ["python", "-c", "import os, uvicorn; uvicorn.run('app.main:app', host=os.environ.get('POOL_BIND','0.0.0.0'), port=int(os.environ.get('POOL_PORT','8080')), log_level='info')"]
