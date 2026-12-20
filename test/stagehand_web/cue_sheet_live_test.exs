defmodule StagehandWeb.CueSheetLiveTest do
  @moduledoc "The cue sheet editor: scenes, cues, and the empty state that invites the first scene."

  use StagehandWeb.ConnCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.CueSheets

  setup do
    production = production_fixture(%{"title" => "Cue Editor Test Show"})
    cue_sheet = cue_sheet_fixture(production, %{"name" => "Act One"})
    {:ok, conn: log_in_user(build_conn(), admin_fixture()), production: production, cue_sheet: cue_sheet}
  end

  test "an empty cue sheet invites the first scene", ctx do
    {:ok, _view, html} = live(ctx.conn, ~p"/cue-sheets/#{ctx.cue_sheet.id}")

    assert html =~ "This cue sheet has no scenes yet"
    assert html =~ "Add a scene"
    assert html =~ "Act One"
  end

  test "the cue sheet list links to the editor and run mode", ctx do
    cue_fixture(scene_fixture(ctx.cue_sheet))

    {:ok, _view, html} = live(ctx.conn, ~p"/productions/#{ctx.production.id}/cue-sheets")

    assert html =~ "Act One"
    assert html =~ ~p"/cue-sheets/#{ctx.cue_sheet.id}"
    assert html =~ ~p"/cue-sheets/#{ctx.cue_sheet.id}/run"
  end

  test "adds a scene and then a lighting cue", ctx do
    {:ok, view, _html} = live(ctx.conn, ~p"/cue-sheets/#{ctx.cue_sheet.id}")

    html =
      view
      |> form("#new-scene-form", %{"scene" => %{"number" => "1", "title" => "The wood near Athens"}})
      |> render_submit()

    assert html =~ "The wood near Athens"
    assert [scene] = CueSheets.list_scenes(ctx.cue_sheet.id)

    view |> element("button[phx-click='toggle_add_cue'][phx-value-id='#{scene.id}']") |> render_click()

    html =
      view
      |> form("#new-cue-#{scene.id}", %{
        "cue" => %{
          "cue_number" => "LX 1",
          "cue_type" => "lighting",
          "description" => "Moonlight to 40% on the cyc.",
          "standby_text" => "Standby LX 1 on the top of the scene."
        }
      })
      |> render_submit()

    assert html =~ "LX 1"
    assert html =~ "Lighting"
    assert html =~ "Moonlight to 40%"

    assert [cue] = CueSheets.list_cues(scene.id)
    assert cue.cue_type == "lighting"
    assert cue.standby_text == "Standby LX 1 on the top of the scene."
  end

  test "rejects a cue with no cue number and writes nothing", ctx do
    scene = scene_fixture(ctx.cue_sheet)
    {:ok, view, _html} = live(ctx.conn, ~p"/cue-sheets/#{ctx.cue_sheet.id}")

    view |> element("button[phx-click='toggle_add_cue'][phx-value-id='#{scene.id}']") |> render_click()

    html =
      view
      |> form("#new-cue-#{scene.id}", %{
        "cue" => %{"cue_number" => "", "cue_type" => "lighting", "description" => "Nope"}
      })
      |> render_submit()

    assert html =~ "be blank"
    assert CueSheets.list_cues(scene.id) == []
  end

  test "edits and deletes a scene and a cue", ctx do
    scene = scene_fixture(ctx.cue_sheet, %{"number" => "1", "title" => "Old title"})
    cue = cue_fixture(scene, %{"cue_number" => "LX 1"})

    {:ok, view, _html} = live(ctx.conn, ~p"/cue-sheets/#{ctx.cue_sheet.id}")

    view |> element("button[phx-click='start_scene_edit'][phx-value-id='#{scene.id}']") |> render_click()

    html =
      view
      |> form("#edit-scene-#{scene.id}", %{
        "scene_edit" => %{"number" => "1", "title" => "New title"}
      })
      |> render_submit()

    assert html =~ "New title"
    assert CueSheets.get_scene(scene.id).title == "New title"

    view |> element("button[phx-click='start_cue_edit'][phx-value-id='#{cue.id}']") |> render_click()

    html =
      view
      |> form("#edit-cue-#{cue.id}", %{
        "cue_edit" => %{
          "cue_number" => "LX 1",
          "cue_type" => "sound",
          "description" => "Wind bed in.",
          "standby_text" => "Standby sound 1."
        }
      })
      |> render_submit()

    assert html =~ "Sound"
    assert CueSheets.get_cue(cue.id).cue_type == "sound"

    view |> element("button[phx-click='delete_cue'][phx-value-id='#{cue.id}']") |> render_click()
    assert CueSheets.list_cues(scene.id) == []

    view |> element("button[phx-click='delete_scene'][phx-value-id='#{scene.id}']") |> render_click()
    assert CueSheets.list_scenes(ctx.cue_sheet.id) == []
  end

  test "creates a new cue sheet from the production", ctx do
    {:ok, view, _html} = live(ctx.conn, ~p"/productions/#{ctx.production.id}/cue-sheets/new")

    assert {:ok, _view, html} =
             view
             |> form("#cue-sheet-form", %{
               "cue_sheet" => %{"name" => "Act Two", "description" => "Interval to the call."}
             })
             |> render_submit()
             |> follow_redirect(ctx.conn)

    assert html =~ "Act Two"
    assert html =~ "Add a scene"

    names = CueSheets.list_cue_sheets(ctx.production.id) |> Enum.map(& &1.name)
    assert "Act Two" in names
  end
end
