import Config

# Runtime configuration for releases. Everything has a working default so the
# app boots on a fresh clone with no .env file and no manual setup.
if config_env() == :prod do
  env = fn name, fallback ->
    case System.get_env(name) do
      value when value in [nil, ""] -> fallback
      value -> value
    end
  end

  config :stagehand, Stagehand.Repo,
    database: Path.expand(env.("DATABASE_PATH", "../stagehand_prod.db"), __DIR__),
    pool_size: String.to_integer(env.("POOL_SIZE", "10")),
    busy_timeout: 5_000

  config :stagehand, StagehandWeb.Endpoint,
    server: true,
    http: [ip: {0, 0, 0, 0}, port: String.to_integer(env.("PORT", "4000"))],
    secret_key_base: env.("SECRET_KEY_BASE", "cenius-dev-4f1b8a6d2e7c90531b6d8f2a4c7e1903a3c5b7d9e0f264183f5a7c9b1d3e5079")

  config :logger, level: :info
end
