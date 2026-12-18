#!/usr/bin/env bash
# Cloud Agent install for MuseHub. Idempotent. Run from the repository root.
# Linux agents need PostgreSQL 17 binaries at the path the migration tests
# hard-code (/opt/homebrew/opt/postgresql@17/bin). This links the distro
# binaries there. It does not start a shared database.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

PG_BIN_LINK="/opt/homebrew/opt/postgresql@17/bin"
PG_BIN_REAL="/usr/lib/postgresql/17/bin"

if [[ ! -x /usr/bin/tmux ]]; then
  sudo apt-get update
  sudo apt-get install -y tmux
fi

if [[ ! -x "${PG_BIN_REAL}/initdb" ]]; then
  sudo apt-get update
  sudo apt-get install -y postgresql-common ca-certificates
  sudo /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y
  sudo apt-get install -y postgresql-17
fi

sudo mkdir -p "$(dirname "${PG_BIN_LINK}")"
sudo ln -sfn "${PG_BIN_REAL}" "${PG_BIN_LINK}"

for tool in initdb postgres pg_ctl; do
  test -f "${PG_BIN_LINK}/${tool}"
done

# The package starts a system cluster. Migration tests create a private cluster,
# and long-running processes belong in start, not install.
if command -v pg_ctlcluster >/dev/null 2>&1; then
  sudo pg_ctlcluster 17 main stop || true
fi

cargo fetch --locked
yarn --cwd web install --frozen-lockfile
./scripts/setup-mcp-matrix-python-deps.sh
cargo build --workspace --locked --bins --tests
