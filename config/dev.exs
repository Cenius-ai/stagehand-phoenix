import Config

# Reads an env var, treating "unset" and "empty" (as produced by `cp .env.example
# .env`) the same so the in-code dev defaults always win.
env = fn name, fallback ->
  case System.get_env(name) do
    value when value in [nil, ""] -> fallback
    value -> value
  end
end

# Embedded SQLite database, stored as a relative file inside the project.
# Override with DATABASE_PATH when you want it somewhere else.
config :stagehand, Stagehand.Repo,
  database: Path.expand(env.("DATABASE_PATH", "../stagehand_dev.db"), __DIR__),
  pool_size: 5,
  busy_timeout: 5_000,
  stacktrace: true,
  show_sensitive_data_on_connection_error: true

config :stagehand, StagehandWeb.Endpoint,
  http: [
    ip: {0, 0, 0, 0},
    port: String.to_integer(env.("PORT", "4000"))
  ],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: env.("SECRET_KEY_BASE", "cenius-dev-4f1b8a6d2e7c90531b6d8f2a4c7e1903a3c5b7d9e0f264183f5a7c9b1d3e5079"),
  watchers: []

# Reload the browser when views or static assets change.
config :stagehand, StagehandWeb.Endpoint,
  live_reload: [
    patterns: [
      ~r"priv/static/.*\.(js|css|png|svg|woff2)$",
      ~r"lib/stagehand_web/(live|components)/.*\.(ex|heex)$",
      ~r"lib/stagehand_web/router\.ex$"
    ]
  ]

config :logger, :default_formatter, format: "[$level] $message\n"
config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true
