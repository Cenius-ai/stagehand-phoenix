# INSTALL.md — Stagehand

Stagehand is a single Phoenix application with an embedded SQLite database.
There is no database server to run, no external service to configure and no
secret you must provide before the first boot.

## 1. Prerequisites (install these yourself)

Stagehand does not install system packages. Please provide:

| Requirement | Why | Check |
| --- | --- | --- |
| Elixir 1.17 | Application runtime | `elixir --version` |
| Erlang/OTP 27 | Ships with Elixir | `erl -version` |
| `gcc` and `make` | Builds the SQLite driver's native NIF (`exqlite`) | `gcc --version` |
| ~200 MB disk | Dependencies, build output and the database file | — |

There is no PostgreSQL/MySQL requirement: the datastore is an embedded SQLite
file created inside the project directory (`stagehand_dev.db`).

## 2. Install dependencies, migrate and seed

The package manager is **Mix** (this project's `mix.lock` is the committed
lockfile for Hex packages — do not introduce an alternative).

```bash
bash install.sh
```

`install.sh` runs, in order: `mix local.hex --force`,
`mix local.rebar --force`, `mix deps.get`, `mix compile`, `mix ecto.create`,
`mix ecto.migrate`, `mix run priv/repo/seeds.exs`, then **exits**. It is safe to
re-run: migrations are incremental and the seed checks before inserting.

If you prefer the individual steps:

```bash
mix local.hex --force        # one-time, non-interactive
mix local.rebar --force
mix deps.get                 # dependencies (network needed here only)
mix compile                  # compiles all code and HEEx templates
mix ecto.create              # creates the SQLite file
mix ecto.migrate             # applies priv/repo/migrations
```

## 3. Seed the demo workspace (its own step)

```bash
mix ecto.seed                # or: mix run priv/repo/seeds.exs
```

This is idempotent — run it as often as you like. It creates:

- the demo accounts (`cenius@cenius.ai` / `cenius`, plus cast accounts such as
  `nadia@stagehand.dev` / `stagehand`),
- three productions (one in rehearsal, one in planning, one in performance),
- 20+ props across statuses, including checked-out, damaged and lost lines,
- three cue sheets with scenes and lighting/sound cues,
- rehearsals with individual call times for every cast member,
- a roster for each production, including the demo stage manager's own calls.

The same seeding runs automatically (and idempotently) on boot if the database is
empty, so `mix phx.server` is enough on a truly fresh clone.

## 4. Run it in development

```bash
mix phx.server
```

- Binds `0.0.0.0` and honours `$PORT` (default `4000`), so
  <http://localhost:4000> works out of the box.
- Sign in with `cenius@cenius.ai` / `cenius`.
- `mix phx.server` is the only start command needed; nothing compiles or
  downloads at boot beyond what `install.sh` already produced.

## 5. Configuration (all optional)

Copy `.env.example` to `.env` if you want to override anything — Stagehand boots
with none of it set:

| Variable | Default | Notes |
| --- | --- | --- |
| `SECRET_KEY_BASE` | built-in dev value | Signs cookies/LiveView tokens. Set a 64+ character random value in production: `openssl rand -hex 40`. A blank value falls back to the built-in dev default. |
| `PORT` | `4000` | HTTP port. |
| `DATABASE_PATH` | `stagehand_dev.db` | SQLite file, relative to the project root. In `MIX_ENV=prod` the default is `stagehand_prod.db`. |

## 6. Run the test suite

```bash
mix test
```

The `test` alias creates and migrates `stagehand_test.db` first. No network and
no external services are used.

## 7. Production build (optional)

```bash
MIX_ENV=prod mix deps.get
MIX_ENV=prod mix compile
MIX_ENV=prod mix ecto.create
MIX_ENV=prod mix ecto.migrate
MIX_ENV=prod mix run priv/repo/seeds.exs
MIX_ENV=prod mix phx.server
```

Set `SECRET_KEY_BASE` to a strong random value. Demo accounts are for
preview/evaluation — remove them and change the seed before a real deploy.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `Shall I install Hex?` prompt hangs | Run `mix local.hex --force && mix local.rebar --force` first (`install.sh` does). |
| `could not compile dependency :exqlite` | Install a C toolchain (`gcc`, `make`) and re-run `bash install.sh`. |
| Port 4000 already in use | Start with another port: `PORT=4001 mix phx.server`. |
| "database is locked" | Another `mix phx.server` is still running; stop it, or delete `stagehand_dev.db*` and re-run `bash install.sh`. |
| You want a clean slate | `rm -f stagehand_dev.db*` then `bash install.sh`. |
