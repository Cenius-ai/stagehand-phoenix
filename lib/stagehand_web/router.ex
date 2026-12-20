defmodule StagehandWeb.Router do
  use StagehandWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {StagehandWeb.Layouts, :root}
    plug :protect_from_forgery

    plug :put_secure_browser_headers, %{
      "content-security-policy" =>
        "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; " <>
          "img-src 'self' data:; font-src 'self'; connect-src 'self' ws: wss:; " <>
          "base-uri 'self'; frame-ancestors 'none'; form-action 'self'",
      "x-frame-options" => "DENY",
      "referrer-policy" => "strict-origin-when-cross-origin",
      "x-content-type-options" => "nosniff"
    }
  end

  @mount_current_user {StagehandWeb.UserAuth, :mount_current_user}
  @require_authenticated {StagehandWeb.UserAuth, :require_authenticated}
  @require_admin {StagehandWeb.UserAuth, :require_admin}

  scope "/", StagehandWeb do
    pipe_through :browser

    get "/health", HealthController, :show

    post "/sign-in", SessionController, :create
    post "/sign-up", SessionController, :register
    delete "/sign-out", SessionController, :delete

    live_session :public, on_mount: [@mount_current_user] do
      live "/", HomeLive, :index
      live "/sign-in", Auth.SignInLive, :new
      live "/sign-up", Auth.SignUpLive, :new
    end

    # Stage management only: everything that mutates production data.
    live_session :stage_management, on_mount: [@mount_current_user, @require_authenticated, @require_admin] do
      live "/productions/new", ProductionLive.New, :new
      live "/productions/:id/edit", ProductionLive.Edit, :edit
      live "/productions/:id/cast", CastLive.Index, :index

      live "/productions/:id/props", PropLive.Index, :index
      live "/productions/:id/props/new", PropLive.New, :new
      live "/productions/:id/props/:prop_id", PropLive.Show, :show
      live "/productions/:id/props/:prop_id/edit", PropLive.Edit, :edit

      live "/productions/:id/cue-sheets", CueSheetLive.Index, :index
      live "/productions/:id/cue-sheets/new", CueSheetLive.New, :new
      live "/cue-sheets/:id", CueSheetLive.Edit, :edit
      live "/cue-sheets/:id/run", RunLive.Show, :show

      live "/productions/:id/rehearsals", RehearsalLive.Index, :index
      live "/productions/:id/rehearsals/new", RehearsalLive.New, :new
      live "/rehearsals/:id/call-times", RehearsalLive.Show, :show
    end

    # Screens every signed-in person can open. Cast members see productions
    # read-only, and only ever their own call times.
    live_session :authenticated, on_mount: [@mount_current_user, @require_authenticated] do
      live "/dashboard", DashboardLive.Index, :index
      live "/productions", ProductionLive.Index, :index
      live "/productions/:id", ProductionLive.Show, :show
      live "/my/calls", MyCallsLive.Index, :index
    end

  end
end
