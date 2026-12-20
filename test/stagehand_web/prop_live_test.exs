defmodule StagehandWeb.PropLiveTest do
  @moduledoc """
  Drives the prop inventory the way a stage manager does: read the list, add a
  prop through the form, edit it, check it out, filter and search.
  """

  use StagehandWeb.ConnCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.Props

  setup do
    production = production_fixture()
    admin = admin_fixture()
    {:ok, conn: log_in_user(build_conn(), admin), production: production, admin: admin}
  end

  test "lists props with their status pills and counts", %{conn: conn, production: production} do
    prop_fixture(production, %{"name" => "Fairy crown", "status" => "checked_out"})
    prop_fixture(production, %{"name" => "Wine jug", "status" => "available"})

    {:ok, _view, html} = live(conn, ~p"/productions/#{production.id}/props")

    assert html =~ "Fairy crown"
    assert html =~ "Checked out"
    assert html =~ "Wine jug"
    assert html =~ "Prop inventory"
  end

  test "an empty inventory invites the first prop", %{conn: conn, production: production} do
    {:ok, _view, html} = live(conn, ~p"/productions/#{production.id}/props")

    assert html =~ "No props in the inventory"
    assert html =~ "Add the first prop"
  end

  test "adds a prop through the form and it survives a reload", %{conn: conn, production: production} do
    {:ok, view, _html} = live(conn, ~p"/productions/#{production.id}/props/new")

    assert {:ok, _view, html} =
             view
             |> form("#prop-form", %{
               "prop" => %{
                 "name" => "Brass hand bell",
                 "category" => "Hand prop",
                 "status" => "available",
                 "location" => "Prop table, stage left",
                 "quantity" => "2",
                 "notes" => "Used in the wedding feast."
               }
             })
             |> render_submit()
             |> follow_redirect(conn)

    assert html =~ "Brass hand bell"

    # A fresh mount is the equivalent of a full page reload.
    {:ok, _view, reloaded} = live(conn, ~p"/productions/#{production.id}/props")
    assert reloaded =~ "Brass hand bell"
    assert reloaded =~ "Prop table, stage left"

    assert [prop] = Props.list_props(production.id, search: "brass")
    assert prop.quantity == 2
  end

  test "a prop with no name is rejected and nothing is written", %{conn: conn, production: production} do
    {:ok, view, _html} = live(conn, ~p"/productions/#{production.id}/props/new")

    html =
      view
      |> form("#prop-form", %{"prop" => %{"name" => "", "quantity" => "1"}})
      |> render_submit()

    assert html =~ "be blank"
    assert Props.list_props(production.id) == []
  end

  test "a non-positive quantity is rejected at the field", %{conn: conn, production: production} do
    {:ok, view, _html} = live(conn, ~p"/productions/#{production.id}/props/new")

    html =
      view
      |> form("#prop-form", %{"prop" => %{"name" => "Zero bells", "quantity" => "0"}})
      |> render_submit()

    assert html =~ "whole number between 1 and 999"
    assert Props.list_props(production.id) == []
  end

  test "editing a prop updates the record and the detail screen", %{conn: conn, production: production} do
    prop = prop_fixture(production, %{"name" => "Old name", "location" => "Prop table"})

    {:ok, view, _html} = live(conn, ~p"/productions/#{production.id}/props/#{prop.id}/edit")

    assert {:ok, _view, html} =
             view
             |> form("#prop-form", %{
               "prop" => %{
                 "name" => "Renamed bell",
                 "category" => prop.category,
                 "status" => prop.status,
                 "location" => "Props cabinet 2",
                 "quantity" => "1"
               }
             })
             |> render_submit()
             |> follow_redirect(conn)

    assert html =~ "Renamed bell"
    assert Props.get_prop(production.id, prop.id).location == "Props cabinet 2"
  end

  test "checking a prop out and returning it updates the row and the database", ctx do
    prop = prop_fixture(ctx.production, %{"name" => "Rustic wine jug"})

    {:ok, view, _html} = live(ctx.conn, ~p"/productions/#{ctx.production.id}/props")

    html =
      view
      |> element("button[phx-value-id='#{prop.id}'][phx-value-status='checked_out']")
      |> render_click()

    assert html =~ "checked out"
    assert Props.get_prop(ctx.production.id, prop.id).status == "checked_out"

    html =
      view
      |> element("button[phx-value-id='#{prop.id}'][phx-value-status='available']")
      |> render_click()

    assert html =~ "is now available"
    assert Props.get_prop(ctx.production.id, prop.id).status == "available"
  end

  test "search and the status filter narrow the list and keep the URL", ctx do
    prop_fixture(ctx.production, %{"name" => "Fairy crown", "status" => "available"})
    prop_fixture(ctx.production, %{"name" => "Bottom's ass head", "status" => "damaged"})

    {:ok, view, _html} = live(ctx.conn, ~p"/productions/#{ctx.production.id}/props")

    html = view |> form("#prop-filters", %{"q" => "crown"}) |> render_change()
    assert html =~ "Fairy crown"
    refute html =~ "Bottom"

    assert_patch(view, ~p"/productions/#{ctx.production.id}/props?q=crown")

    # Filters compose: a search with no damaged match shows the filtered empty state.
    html = view |> element("a[href*='status=damaged']") |> render_click()
    assert html =~ "No props match that filter"
    assert html =~ "Clear filters"

    # Clearing the search then filtering by status shows the damaged prop.
    view |> form("#prop-filters", %{"q" => ""}) |> render_change()
    html = view |> element("a[href*='status=damaged']") |> render_click()

    assert html =~ "ass head"
    refute html =~ "Fairy crown"
  end

  test "deleting a prop removes it after confirmation", ctx do
    prop = prop_fixture(ctx.production, %{"name" => "Practice sword"})

    {:ok, view, _html} = live(ctx.conn, ~p"/productions/#{ctx.production.id}/props")

    html = view |> element("button[phx-click='delete'][phx-value-id='#{prop.id}']") |> render_click()

    assert html =~ "removed from the inventory"
    assert Props.list_props(ctx.production.id) == []
  end

  test "a cast member cannot reach the inventory", ctx do
    cast = user_fixture()
    conn = log_in_user(build_conn(), cast)

    assert {:error, {:redirect, %{to: "/my/calls"}}} =
             live(conn, ~p"/productions/#{ctx.production.id}/props")
  end
end
