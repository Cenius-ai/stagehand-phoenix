defmodule StagehandWeb.ProductionLiveTest do
  @moduledoc "Creating a production and the workspace's empty states."

  use StagehandWeb.ConnCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.Productions

  setup do
    %{conn: log_in_user(build_conn(), admin_fixture())}
  end

  test "an empty list invites the first production", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/productions")

    assert html =~ "No productions yet"
    assert html =~ "Create the first production"
  end

  test "creates a production from the form and opens its workspace", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/productions/new")

    assert {:ok, _view, html} =
             view
             |> form("#production-form", %{
               "production" => %{
                 "title" => "The Glass Menagerie",
                 "playwright" => "Tennessee Williams",
                 "venue" => "Studio 2",
                 "status" => "planning",
                 "start_date" => "2026-11-02",
                 "end_date" => "2026-11-28",
                 "description" => "Studio season opener."
               }
             })
             |> render_submit()
             |> follow_redirect(conn)

    assert html =~ "The Glass Menagerie"
    assert html =~ "Studio 2"

    assert [production] = Productions.list_productions()
    assert production.playwright == "Tennessee Williams"
    assert production.start_date == ~D[2026-11-02]
  end

  test "rejects a closing night before the opening night", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/productions/new")

    html =
      view
      |> form("#production-form", %{
        "production" => %{
          "title" => "Backwards Show",
          "venue" => "The Test Theatre",
          "status" => "planning",
          "start_date" => "2026-11-20",
          "end_date" => "2026-11-01"
        }
      })
      |> render_submit()

    assert html =~ "must be on or after the opening date"
    assert Productions.list_productions() == []
  end

  test "a production with no props, cues or calls shows inviting empty states", %{conn: conn} do
    production = production_fixture(%{"title" => "Brand New Show"})

    {:ok, _view, html} = live(conn, ~p"/productions/#{production.id}")

    assert html =~ "Brand New Show"
    assert html =~ "No props tracked for this production yet"
    assert html =~ "No cue sheets yet"
    assert html =~ "Nobody is on the roster yet"
    assert html =~ "No rehearsals scheduled yet"
  end

  test "archive closes the production", %{conn: conn} do
    production = production_fixture(%{"title" => "Closing Soon"})

    {:ok, view, _html} = live(conn, ~p"/productions/#{production.id}")
    view |> element("button[phx-click='archive']") |> render_click()

    assert Productions.get_production(production.id).status == "closed"
  end

  test "an unknown production redirects to the list", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/productions"}}} =
             live(conn, ~p"/productions/#{Ecto.UUID.generate()}")
  end
end
