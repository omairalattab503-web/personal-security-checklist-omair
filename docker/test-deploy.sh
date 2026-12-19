#!/usr/bin/env bash
set -euo pipefail
script="$(cd "$(dirname "$0")" && pwd)/deploy.sh"
export HOME
HOME=$(mktemp -d)
trap 'rm -rf "$HOME"' EXIT
mkdir -p "$HOME/nexaryx/docker"
digest=sha256:$(printf '%064d' 1)
flock() { :; }
docker() {
  echo "$NEXARYX_IMAGE $*" >> "$HOME/log"
  case "$*" in
    *' ps -q web') echo running ;;
    'inspect '*) echo previous ;;
    'pull '*) [[ "$scenario" != offline ]] ;;
    *' up -d '*) [[ "$scenario" == success || "$NEXARYX_IMAGE" == nexaryx-studio:rollback ]] ;;
  esac
}
export -f docker flock
export scenario=success
if bash "$script" <<< invalid; then exit 1; fi
[[ ! -e "$HOME/log" ]]
bash "$script" <<< "$digest"
grep -q "@$digest$" "$HOME/nexaryx/docker/.deployed-image"
scenario=offline
: > "$HOME/log"
if bash "$script" <<< "$digest"; then exit 1; fi
if grep -q ' up -d ' "$HOME/log"; then exit 1; fi
scenario=unhealthy
if bash "$script" <<< "$digest"; then exit 1; fi
grep -q '^nexaryx-studio:rollback .* up -d ' "$HOME/log"
echo 'Deployment simulation passed'
