#!/usr/bin/env bash
# Installed on the VPS. The SSH key only supplies a registry digest.
set -euo pipefail
cd "$HOME/nexaryx/docker"
exec 9>.deploy.lock
flock -n 9 || { echo "Deployment already running" >&2; exit 1; }
read -r digest
[[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]] || exit 2
export NEXARYX_IMAGE="ghcr.io/omairalattab503-web/personal-security-checklist-omair/studio@$digest"
compose() { docker compose --env-file .env -f studio.yml "$@"; }
compose config -q
docker pull "$NEXARYX_IMAGE"
current=$(compose ps -q web)
previous=''
if [[ -n "$current" ]]; then
  previous=$(docker inspect -f '{{.Image}}' "$current")
  docker tag "$previous" nexaryx-studio:rollback
fi
start() {
  compose up -d --no-build --pull never --wait --wait-timeout 100 web
}
if start; then
  printf '%s\n' "$NEXARYX_IMAGE" > .deployed-image
  echo "Studio ready at $digest"
else
  echo 'Deployment failed' >&2
  if [[ -n "$previous" ]]; then
    export NEXARYX_IMAGE=nexaryx-studio:rollback
    start || { echo 'Rollback failed' >&2; exit 1; }
    echo 'Previous image restored' >&2
  else
    compose stop web
  fi
  exit 1
fi
