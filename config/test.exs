import Config

# Reads an env var, treating "unset" and "empty" (as produced by `cp .env.example
# .env`) the same so the in-code dev defaults always win.
env = fn name, fallback ->
  case System.get_env(name) do
    value when value in [nil, ""] -> fallback
    value -> value
  end
end

# A throwaway file database, migrated by the `test` alias in mix.exs.
config :stagehand, Stagehand.Repo,
  database: Path.expand(env.("TEST_DATABASE_PATH", "../stagehand_test.db"), __DIR__),
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 5,
  journal_mode: :wal,
  busy_timeout: 10_000

config :stagehand, StagehandWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: env.("SECRET_KEY_BASE", "cenius-dev-4f1b8a6d2e7c90531b6d8f2a4c7e1903a3c5b7d9e0f264183f5a7c9b1d3e5079"),
  server: false

# The boot path must not migrate or seed underneath the test sandbox.
config :stagehand, auto_bootstrap: false

config :logger, level: :warning

# Keep the suite fast — never use this cost in production.
config :bcrypt_elixir, log_rounds: 4

config :phoenix, :plug_init_mode, :runtime
config :phoenix_live_view, enable_expensive_runtime_checks: true
config :phoenix, sort_verified_routes_query_params: true
