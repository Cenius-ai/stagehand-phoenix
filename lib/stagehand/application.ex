defmodule Stagehand.Application do
  @moduledoc false

  use Application

  require Logger

  @impl true
  def start(_type, _args) do
    bootstrap_database()

    children = [
      Stagehand.Repo,
      {Phoenix.PubSub, name: Stagehand.PubSub},
      StagehandWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: Stagehand.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # The embedded database auto-creates, auto-migrates and auto-seeds on the normal
  # boot path, so `mix phx.server` on a fresh clone serves a populated app even if
  # install.sh never ran (warm containers, impatient users).
  defp bootstrap_database do
    if Application.get_env(:stagehand, :auto_bootstrap, false) do
      migrate_and_seed()
    end
  end

  defp migrate_and_seed do
    migrations = Application.app_dir(:stagehand, "priv/repo/migrations")

    result =
      Ecto.Migrator.with_repo(Stagehand.Repo, fn repo ->
        Ecto.Migrator.run(repo, migrations, :up, all: true, log: false)
        Stagehand.Seeds.run_if_empty()
      end)

    case result do
      {:ok, _repo, _started} ->
        :ok

      {:error, reason} ->
        Logger.warning("Stagehand database bootstrap skipped: #{inspect(reason)}")
    end
  rescue
    error ->
      Logger.warning("Stagehand database bootstrap skipped: #{Exception.message(error)}")
  end
end
