defmodule StagehandWeb.SessionController do
  @moduledoc """
  Establishes and clears the signed session. Sign-in and sign-up forms are
  rendered by LiveViews (so they validate live) and submitted here, because only
  a controller plug can write the session cookie.
  """

  use StagehandWeb, :controller

  alias Stagehand.Accounts

  @invalid_credentials "Email or password is incorrect."

  def create(conn, %{"user" => %{"email" => email, "password" => password} = params}) do
    return_to = safe_return_to(params["return_to"])

    case Accounts.authenticate(email, password) do
      {:ok, user} ->
        conn
        |> renew_session()
        |> put_session(:user_id, user.id)
        |> put_flash(:info, "Signed in as #{user.name}.")
        |> redirect(to: return_to || landing_path(user))

      {:error, _reason} ->
        conn
        |> put_flash(:error, @invalid_credentials)
        |> redirect(to: return_to_sign_in(return_to))
    end
  end

  # One-click demo sign-in: the credentials come from config, never from the form.
  def create(conn, %{"demo" => "admin"}) do
    demo = Application.get_env(:stagehand, :demo_account, %{})

    case Accounts.authenticate(demo[:email] || "cenius@cenius.ai", demo[:password] || "cenius") do
      {:ok, user} ->
        conn
        |> renew_session()
        |> put_session(:user_id, user.id)
        |> put_flash(:info, "Signed in with the demo stage management account.")
        |> redirect(to: "/dashboard")

      {:error, _reason} ->
        conn
        |> put_flash(:error, @invalid_credentials)
        |> redirect(to: "/sign-in")
    end
  end

  def create(conn, _params) do
    conn
    |> put_flash(:error, @invalid_credentials)
    |> redirect(to: "/sign-in")
  end

  def register(conn, %{"user" => attrs}) do
    # Self-registration always creates a cast account; the role is server-side.
    case Accounts.register_user(attrs) do
      {:ok, user} ->
        conn
        |> renew_session()
        |> put_session(:user_id, user.id)
        |> put_flash(:info, "Welcome to Stagehand, #{user.name}.")
        |> redirect(to: "/dashboard")

      {:error, changeset} ->
        conn
        |> put_flash(:error, first_error(changeset))
        |> redirect(to: "/sign-up")
    end
  end

  def register(conn, _params) do
    conn
    |> put_flash(:error, "Name, email and password are all required.")
    |> redirect(to: "/sign-up")
  end

  def delete(conn, _params) do
    conn
    |> renew_session()
    |> delete_session(:user_id)
    |> put_flash(:info, "Signed out.")
    |> redirect(to: "/sign-in")
  end

  # Rotates the session on sign-in/sign-out so a fixated session cannot be reused.
  defp renew_session(conn), do: configure_session(conn, renew: true)

  defp landing_path(%{role: "admin"}), do: "/dashboard"
  defp landing_path(_user), do: "/dashboard"

  # Only ever redirect to a local path — never to another host.
  defp safe_return_to(path) when is_binary(path) do
    case path do
      "/" <> rest when rest != "" -> if String.starts_with?(path, "//"), do: nil, else: path
      _ -> nil
    end
  end

  defp safe_return_to(_), do: nil

  defp return_to_sign_in(nil), do: "/sign-in"

  defp return_to_sign_in(path),
    do: "/sign-in?return_to=" <> URI.encode_www_form(path)

  defp first_error(changeset) do
    {field, {message, _opts}} = List.first(changeset.errors)

    field
    |> Phoenix.Naming.humanize()
    |> Kernel.<>(" ")
    |> Kernel.<>(message)
  end
end
