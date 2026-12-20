#!/usr/bin/env bash
# Stagehand — one-command setup.
#
# Installs dependencies, creates and migrates the embedded SQLite database and
# loads the demo workspace, then EXITS. It never starts the server: start that
# separately with `mix phx.server`.
#
# Run it as:  bash install.sh
set -euo pipefail

cd "$(dirname "$0")"

export MIX_ENV="${MIX_ENV:-dev}"
export HEX_HTTP_CONCURRENCY=1
export CI="${CI:-true}"

echo "==> Installing Hex and rebar (non-interactive)"
mix local.hex --force
mix local.rebar --force

echo "==> Fetching Elixir dependencies"
mix deps.get

echo "==> Compiling (all code and every HEEx template)"
mix compile

echo "==> Creating the embedded database (skipped when it already exists)"
if ! mix ecto.create --quiet; then
  echo "    database already present, continuing"
fi

echo "==> Applying migrations"
mix ecto.migrate

echo "==> Seeding the demo workspace (idempotent)"
mix run priv/repo/seeds.exs

cat <<'EOF'

Setup complete.

Start Stagehand with:
    mix phx.server            # http://localhost:4000 (honours $PORT)

Sign in with the demo accounts printed on the sign-in screen:
    cenius@cenius.ai / cenius        stage management (admin)
    nadia@stagehand.dev / stagehand  cast member

Demo accounts exist for evaluation only — remove them before a production deploy.
EOF
