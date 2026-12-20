import Config

config :stagehand,
  ecto_repos: [Stagehand.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true],
  # Auto-create + auto-migrate + auto-seed the embedded database on the normal
  # boot path so a fresh clone boots into a populated app with no manual setup.
  auto_bootstrap: true

# The standard demo account. Seeded by priv/repo/seeds.exs, shown on the sign-in
# screen and used by the one-click "sign in as demo admin" control.
config :stagehand, :demo_account, %{
  name: "Cenius Rookwood",
  email: "cenius@cenius.ai",
  username: "cenius",
  password: "cenius"
}

config :stagehand, StagehandWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: StagehandWeb.ErrorHTML, json: StagehandWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Stagehand.PubSub,
  live_view: [signing_salt: "stagehand-live-view-salt"]

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
