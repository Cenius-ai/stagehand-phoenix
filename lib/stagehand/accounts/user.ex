defmodule Stagehand.Accounts.User do
  @moduledoc """
  A person using Stagehand. `role` is either `"admin"` (stage manager, director —
  manages productions and their data) or `"cast"` (sees their own call times).
  """

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  @roles ~w(admin cast)
  @email_format ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/

  schema "users" do
    field :name, :string
    field :email, :string
    field :role, :string, default: "cast"
    field :password_hash, :string
    field :password, :string, virtual: true, redact: true

    has_many :production_members, Stagehand.Productions.ProductionMember
    has_many :call_times, Stagehand.Rehearsals.CallTime

    timestamps(type: :utc_datetime)
  end

  def roles, do: @roles

  @doc """
  Profile changeset. Role is deliberately *not* castable here — it is set by
  server code only so it can never arrive from a request body.
  """
  def profile_changeset(user, attrs) do
    user
    |> cast(attrs, [:name, :email])
    |> validate_required([:name, :email])
    |> validate_length(:name, min: 2, max: 80)
    |> validate_format(:email, @email_format, message: "must be a valid email address")
    |> update_change(:email, &normalize_email/1)
    |> validate_length(:email, max: 160)
    |> unique_constraint(:email, name: :users_email_index)
  end

  @doc """
  Registration changeset. `role` comes from the caller (server code), never from
  the submitted attributes.
  """
  def registration_changeset(user, attrs, role \\ "cast") do
    user
    |> profile_changeset(attrs)
    |> cast(attrs, [:password])
    |> validate_required([:password])
    |> validate_length(:password, min: 6, max: 72, message: "must be at least 6 characters")
    |> put_change(:role, normalize_role(role))
    |> put_password_hash()
  end

  @doc "True when the plaintext password matches the stored bcrypt hash."
  def valid_password?(%__MODULE__{password_hash: hash}, password)
      when is_binary(hash) and byte_size(password) > 0 do
    Bcrypt.verify_pass(password, hash)
  end

  def valid_password?(_, _) do
    Bcrypt.no_user_verify()
    false
  end

  defp put_password_hash(changeset) do
    case get_change(changeset, :password) do
      nil -> changeset
      password -> put_change(changeset, :password_hash, Bcrypt.hash_pwd_salt(password))
    end
  end

  defp normalize_role(role) when role in @roles, do: role
  defp normalize_role(_), do: "cast"

  defp normalize_email(email) when is_binary(email) do
    email |> String.trim() |> String.downcase()
  end

  defp normalize_email(other), do: other
end
