defmodule Stagehand.AccountsTest do
  use Stagehand.DataCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.Accounts
  alias Stagehand.Accounts.User

  describe "register_user/2" do
    test "persists a user with a bcrypt hash and the cast role by default" do
      email = unique_email("nadia")

      assert {:ok, %User{} = user} =
               Accounts.register_user(%{
                 "name" => "Nadia Okonkwo",
                 "email" => email,
                 "password" => "stagehand-test"
               })

      assert user.role == "cast"
      assert user.name == "Nadia Okonkwo"
      refute user.password_hash == "stagehand-test"
      assert String.starts_with?(user.password_hash, "$2")
      assert User.valid_password?(user, "stagehand-test")
      refute User.valid_password?(user, "wrong-password")
    end

    test "role is set by server code, never by the submitted attributes" do
      assert {:ok, user} =
               Accounts.register_user(
                 %{
                   "name" => "Cenius Rookwood",
                   "email" => unique_email("cenius"),
                   "password" => "stagehand-test",
                   "role" => "admin"
                 },
                 role: "cast"
               )

      assert user.role == "cast"
    end

    test "rejects a duplicate email" do
      %{email: email} = user_fixture()

      assert {:error, changeset} =
               Accounts.register_user(%{
                 "name" => "Someone Else",
                 "email" => String.upcase(email),
                 "password" => "stagehand-test"
               })

      assert {"has already been taken", _} = changeset.errors[:email]
    end

    test "rejects a short password and a malformed email" do
      assert {:error, changeset} =
               Accounts.register_user(%{
                 "name" => "A Name",
                 "email" => "not-an-email",
                 "password" => "123"
               })

      assert changeset.errors[:password]
      assert changeset.errors[:email]
    end
  end

  describe "authenticate/2" do
    test "returns the user for correct credentials" do
      user = user_fixture()

      assert {:ok, found} = Accounts.authenticate(user.email, "stagehand-test")
      assert found.id == user.id
      assert found.email == user.email
    end

    test "returns the same error for a wrong password and an unknown email" do
      user = user_fixture()

      assert {:error, :invalid_credentials} = Accounts.authenticate(user.email, "nope")
      assert {:error, :invalid_credentials} = Accounts.authenticate(unique_email(), "nope")
      assert {:error, :invalid_credentials} = Accounts.authenticate(nil, nil)
    end

    test "email lookup is case and whitespace insensitive" do
      user = user_fixture()

      assert {:ok, found} =
               Accounts.authenticate("  #{String.upcase(user.email)} ", "stagehand-test")

      assert found.id == user.id
    end
  end

  describe "roles" do
    test "list_cast_members returns only cast accounts" do
      cast = user_fixture()
      admin = admin_fixture()

      ids = Accounts.list_cast_members() |> Enum.map(& &1.id)

      assert cast.id in ids
      refute admin.id in ids
    end

    test "admins are created with the admin role" do
      assert %User{role: "admin"} = admin_fixture()
    end
  end
end
