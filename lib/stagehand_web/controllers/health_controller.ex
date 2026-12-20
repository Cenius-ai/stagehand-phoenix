defmodule StagehandWeb.HealthController do
  @moduledoc "Trivial liveness endpoint."

  use StagehandWeb, :controller

  def show(conn, _params) do
    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(200, "ok")
  end
end
