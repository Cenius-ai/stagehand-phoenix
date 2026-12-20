defmodule StagehandWeb.ConnCase do
  @moduledoc """
  Test case for controller and LiveView tests: builds a connection, sets up the
  database sandbox, and can put a user in the session the same way the session
  controller does.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint StagehandWeb.Endpoint

      use StagehandWeb, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import Phoenix.LiveViewTest
      import StagehandWeb.ConnCase

      alias Stagehand.Accounts
    end
  end

  setup tags do
    Stagehand.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end

  @doc """
  Puts the user in the test session, exactly like `SessionController` does after a
  successful sign-in.
  """
  def log_in_user(conn, %{id: id}) do
    conn
    |> Phoenix.ConnTest.init_test_session(%{})
    |> Plug.Conn.put_session(:user_id, id)
  end
end
