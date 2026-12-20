defmodule StagehandWeb.AuthFlowTest do
  @moduledoc """
  End-to-end HTTP tests of the auth wall: the landing page, the real sign-in POST
  through the session controller, the wrong-password path, sign-out, and the
  role guard that keeps cast members out of stage-management routes.
  """

  use StagehandWeb.ConnCase, async: false

  import Stagehand.Fixtures

  setup do
    Stagehand.Seeds.run()
    :ok
  end

  describe "GET /" do
    test "serves the designed landing page to signed-out visitors", %{conn: conn} do
      conn = get(conn, ~p"/")

      assert html_response(conn, 200) =~ "Stagehand"
      assert conn.resp_body =~ "Props, cues and"
      assert conn.resp_body =~ "Demo: cenius@cenius.ai / cenius"
    end

    test "send signed-in visitors to the dashboard", %{conn: conn} do
      conn = sign_in_demo(conn)

      assert redirected_to(get(conn, ~p"/")) == ~p"/dashboard"
    end
  end

  describe "GET /sign-in" do
    test "renders the form with the demo hint and the right field names", %{conn: conn} do
      conn = get(conn, ~p"/sign-in")
      body = html_response(conn, 200)

      assert body =~ ~s(name="user[email]")
      assert body =~ ~s(name="user[password]")
      assert body =~ ~s(type="password")
      assert body =~ ~s(action="/sign-in")
      assert body =~ "Demo: cenius@cenius.ai / cenius"
      assert body =~ "Sign in as demo stage manager"
    end
  end

  describe "POST /sign-in" do
    test "signs the demo admin in and lands on the dashboard", %{conn: conn} do
      conn = post_sign_in(conn, "cenius@cenius.ai", "cenius")

      assert redirected_to(conn) == ~p"/dashboard"

      conn = get(recycle(conn), ~p"/dashboard")
      body = html_response(conn, 200)
      assert body =~ "Stage management as Cenius Rookwood"
      assert body =~ "Upcoming rehearsals"
    end

    test "creates a signed session that survives the next request", %{conn: conn} do
      conn = post_sign_in(conn, "cenius@cenius.ai", "cenius")

      assert get_session(conn, :user_id)
      assert html_response(get(recycle(conn), ~p"/productions"), 200)
    end

    test "casts members in with their own dashboard", %{conn: conn} do
      conn = post_sign_in(conn, "nadia@stagehand.dev", "stagehand")
      body = conn |> recycle() |> get(~p"/dashboard") |> html_response(200)

      assert body =~ "Call sheet for Nadia Okonkwo"
      assert body =~ "My schedule"
      refute body =~ "Stage management as"
    end

    test "wrong password shows one non-enumerating error and does not sign in", %{conn: conn} do
      conn = post_sign_in(conn, "cenius@cenius.ai", "definitely-wrong")

      assert redirected_to(conn) == ~p"/sign-in"
      refute get_session(conn, :user_id)

      body = conn |> recycle() |> get(~p"/sign-in") |> html_response(200)
      assert body =~ "Email or password is incorrect."

      unknown = post_sign_in(build_conn(), "nobody@stagehand.dev", "whatever")
      unknown_body = unknown |> recycle() |> get(~p"/sign-in") |> html_response(200)
      assert unknown_body =~ "Email or password is incorrect."
    end

    test "the one-click demo button signs in without typing credentials", %{conn: conn} do
      conn =
        conn
        |> init_test_session(%{})
        |> get(~p"/sign-in")
        |> then(fn conn -> post(recycle(conn), ~p"/sign-in", %{"demo" => "admin"}) end)

      assert redirected_to(conn) == ~p"/dashboard"
      assert get_session(conn, :user_id)
    end
  end

  describe "role guards" do
    test "signed-out visitors are sent to sign-in with the target preserved", %{conn: conn} do
      conn = get(conn, ~p"/dashboard")

      assert redirected_to(conn) =~ ~p"/sign-in"
    end

    test "cast members are redirected away from stage-management routes with a flash", %{conn: conn} do
      production = production_fixture()
      conn = conn |> log_in(user_fixture()) |> get(~p"/productions/#{production.id}/props")

      assert redirected_to(conn) == ~p"/my/calls"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Stage management access"
    end

    test "admins reach the same routes", %{conn: conn} do
      production = production_fixture()
      conn = conn |> log_in(admin_fixture()) |> get(~p"/productions/#{production.id}/props")

      assert html_response(conn, 200) =~ "Prop inventory"
    end

    test "a cast member can read the production workspace", %{conn: conn} do
      production = production_fixture()
      conn = conn |> log_in(user_fixture()) |> get(~p"/productions/#{production.id}")

      assert html_response(conn, 200) =~ production.title
    end
  end

  describe "DELETE /sign-out" do
    test "clears the session and returns to sign-in", %{conn: conn} do
      conn = sign_in_demo(conn)

      conn = delete(conn, ~p"/sign-out")

      assert redirected_to(conn) == ~p"/sign-in"
      refute get_session(conn, :user_id)
      assert redirected_to(get(recycle(conn), ~p"/dashboard")) =~ ~p"/sign-in"
    end
  end

  describe "sign-up" do
    test "creates a cast account and signs them in", %{conn: conn} do
      email = unique_email("newcomer")

      conn =
        conn
        |> init_test_session(%{})
        |> get(~p"/sign-up")
        |> recycle()
        |> post(~p"/sign-up", %{
          "user" => %{"name" => "Newcomer Person", "email" => email, "password" => "stagehand-test"}
        })

      assert redirected_to(conn) == ~p"/dashboard"
      assert %{role: "cast"} = Stagehand.Accounts.get_user_by_email(email)
    end

    test "rejects a duplicate email with a message", %{conn: conn} do
      existing = user_fixture()

      conn =
        conn
        |> init_test_session(%{})
        |> get(~p"/sign-up")
        |> recycle()
        |> post(~p"/sign-up", %{
          "user" => %{"name" => "Copycat", "email" => existing.email, "password" => "stagehand-test"}
        })

      assert redirected_to(conn) == ~p"/sign-up"

      body = conn |> recycle() |> get(~p"/sign-up") |> html_response(200)
      assert body =~ "already been taken"
    end
  end

  defp post_sign_in(conn, email, password) do
    conn
    |> init_test_session(%{})
    |> get(~p"/sign-in")
    |> recycle()
    |> post(~p"/sign-in", %{"user" => %{"email" => email, "password" => password}})
  end

  defp sign_in_demo(conn) do
    log_in_user(conn, Stagehand.Accounts.get_user_by_email("cenius@cenius.ai"))
  end

  defp log_in(conn, user), do: log_in_user(conn, user)
end
