defmodule Stagehand.Accounts do
  @moduledoc """
  Accounts context: registration, authentication and lookups for the people who
  use Stagehand (stage managers, directors and cast members).
  """

  import Ecto.Query

  alias Stagehand.Accounts.User
  alias Stagehand.Repo

  @doc "All users, ordered by name."
  def list_users do
    Repo.all(from u in User, order_by: [asc: u.name])
  end

  @doc "Users with the cast role, ordered by name."
  def list_cast_members do
    Repo.all(from u in User, where: u.role == "cast", order_by: [asc: u.name])
  end

  def get_user(id) when is_binary(id), do: Repo.get(User, id)
  def get_user(_), do: nil

  def get_user_by_email(email) when is_binary(email) do
    normalized = email |> String.trim() |> String.downcase()
    Repo.get_by(User, email: normalized)
  end

  def get_user_by_email(_), do: nil

  @doc """
  Registers a user. `opts[:role]` defaults to `"cast"` and is applied by server
  code — submitted attributes can never set a role.
  """
  def register_user(attrs, opts \\ []) do
    role = Keyword.get(opts, :role, "cast")

    %User{}
    |> User.registration_changeset(attrs, role)
    |> Repo.insert()
  end

  @doc "Change set for the sign-up form."
  def change_user_registration(%User{} = user, attrs \\ %{}) do
    User.registration_changeset(user, attrs)
  end

  @doc """
  Authenticates by email + password. Returns `{:error, :invalid_credentials}` for
  both unknown emails and wrong passwords, and always runs a bcrypt comparison
  so timing does not distinguish the two cases.
  """
  def authenticate(email, password) when is_binary(email) and is_binary(password) do
    case get_user_by_email(email) do
      %User{} = user ->
        if User.valid_password?(user, password) do
          {:ok, user}
        else
          {:error, :invalid_credentials}
        end

      nil ->
        Bcrypt.no_user_verify()
        {:error, :invalid_credentials}
    end
  end

  def authenticate(_email, _password) do
    Bcrypt.no_user_verify()
    {:error, :invalid_credentials}
  end

  @doc "Creates the demo/admin users used by seeds. Idempotent."
  def upsert_user!(attrs) do
    case get_user_by_email(attrs[:email]) do
      %User{} = user ->
        user

      nil ->
        attrs
        |> Map.new(fn {key, value} -> {to_string(key), value} end)
        |> register_user(role: attrs[:role] || "cast")
        |> case do
          {:ok, user} -> user
          {:error, changeset} -> raise "could not seed user #{inspect(attrs[:email])}: #{inspect(changeset.errors)}"
        end
    end
  end
end
