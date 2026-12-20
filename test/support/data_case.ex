defmodule Stagehand.DataCase do
  @moduledoc """
  Test case for anything that touches the database. Each test runs inside a
  transaction that is rolled back afterwards.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      alias Stagehand.Repo

      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import Stagehand.DataCase
    end
  end

  setup tags do
    Stagehand.DataCase.setup_sandbox(tags)
    :ok
  end

  def setup_sandbox(tags) do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Stagehand.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
  end
end
