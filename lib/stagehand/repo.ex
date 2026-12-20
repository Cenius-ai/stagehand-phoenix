defmodule Stagehand.Repo do
  @moduledoc """
  Persistence layer. Stagehand ships with an embedded SQLite database file
  inside the project so it runs anywhere without an external database service.
  """

  use Ecto.Repo,
    otp_app: :stagehand,
    adapter: Ecto.Adapters.SQLite3
end
