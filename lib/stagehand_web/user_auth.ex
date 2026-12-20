defmodule StagehandWeb.UserAuth do
  @moduledoc """
  Session handling plus the LiveView `on_mount` hooks that enforce the two
  Stagehand roles: `admin` (stage management — manages everything) and `cast`
  (sees productions read-only and only their own call times).
  """

  import Phoenix.LiveView
  import Phoenix.Component, only: [assign: 3]

  alias Stagehand.Accounts

  # LiveView hook: puts the signed-in user (or nil) into assigns so the hooks
  # below can require a role.
  def on_mount(:mount_current_user, _params, session, socket) do
    {:cont, assign(socket, :current_user, current_user_from_session(session))}
  end

  # LiveView hook: requires any signed-in user.
  def on_mount(:require_authenticated, _params, _session, socket) do
    case socket.assigns[:current_user] do
      %{id: _} ->
        {:cont, socket}

      _ ->
        {:halt, redirect_to_sign_in(socket)}
    end
  end

  # LiveView hook: requires the admin (stage management) role.
  def on_mount(:require_admin, _params, _session, socket) do
    case socket.assigns[:current_user] do
      %{role: "admin"} ->
        {:cont, socket}

      %{id: _} ->
        {:halt,
         socket
         |> put_flash(:error, "Stage management access is required for that page.")
         |> redirect(to: "/my/calls")}

      _ ->
        {:halt, redirect_to_sign_in(socket)}
    end
  end

  @doc "Reads the signed-in user from the session (nil when signed out)."
  def current_user_from_session(session) when is_map(session) do
    session |> Map.get("user_id") |> Accounts.get_user()
  end

  def current_user_from_session(_), do: nil

  defp redirect_to_sign_in(socket) do
    socket
    |> put_flash(:error, "Please sign in to continue.")
    |> redirect(to: "/sign-in" <> return_to_query(socket))
  end

  defp return_to_query(socket) do
    case socket.private[:connect_info] do
      %{request_path: path} when is_binary(path) and path not in ["/", "/sign-in"] ->
        "?return_to=" <> URI.encode_www_form(path)

      _ ->
        ""
    end
  end
end
