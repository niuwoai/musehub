#!/usr/bin/env bash
# Cloud Agent start for MuseHub. Idempotent. Run from the repository root.
# Brings up the API on 127.0.0.1:8080 and the Vite console on 127.0.0.1:5173.
set -euo pipefail

ROOT="$(pwd)"
TMUX=/usr/bin/tmux

if ! "${TMUX}" has-session -t musehub_server 2>/dev/null; then
  "${TMUX}" new-session -d -s musehub_server \
    "bash -lc 'cd \"${ROOT}\" && export MUSEHUB_BIND=127.0.0.1:8080 && exec cargo run --quiet --locked -p musehub-server'"
fi

if ! "${TMUX}" has-session -t musehub_web 2>/dev/null; then
  "${TMUX}" new-session -d -s musehub_web \
    "bash -lc 'cd \"${ROOT}\" && exec yarn --cwd web dev --host 127.0.0.1 --port 5173 --strictPort'"
fi

for _ in $(seq 1 90); do
  if curl -sf http://127.0.0.1:8080/healthz >/dev/null \
    && curl -sf -o /dev/null http://127.0.0.1:5173/; then
    exit 0
  fi
  sleep 2
done

echo "MuseHub server or web did not become ready" >&2
/usr/bin/tmux capture-pane -pt musehub_server -S -100 >&2 || true
/usr/bin/tmux capture-pane -pt musehub_web -S -100 >&2 || true
exit 1
