defmodule StagehandWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :stagehand

  # The session is stored in a signed, HTTP-only cookie.
  @session_options [
    store: :cookie,
    key: "_stagehand_key",
    signing_salt: "stagehand-session-salt",
    http_only: true,
    same_site: "Lax"
  ]

  socket "/live", Phoenix.LiveView.Socket,
    websocket: [connect_info: [session: @session_options]],
    longpoll: [connect_info: [session: @session_options]]

  # Everything is served from priv/static — no CDN, no remote fonts, no build step.
  plug Plug.Static,
    at: "/",
    from: :stagehand,
    gzip: false,
    only: StagehandWeb.static_paths()

  if code_reloading? do
    socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
    plug Phoenix.LiveReloader
    plug Phoenix.CodeReloader
  end

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options
  plug StagehandWeb.Router
end
