defmodule StagehandWeb.RunLiveTest do
  @moduledoc "Live GO run mode: advancing, stepping back, the keyboard and the end-of-run summary."

  use StagehandWeb.ConnCase, async: false

  import Stagehand.Fixtures

  # GO must not fire twice from one double event (window keydown plus the focused
  # button), so consecutive events have to be spaced out.
  @gap 200

  setup do
    production = production_fixture(%{"title" => "Run Mode Test Show"})
    cue_sheet = cue_sheet_fixture(production, %{"name" => "Act One"})
    scene = scene_fixture(cue_sheet, %{"number" => "1", "title" => "The wood"})
    second_scene = scene_fixture(cue_sheet, %{"number" => "2", "title" => "The court"})

    first = cue_fixture(scene, %{"cue_number" => "LX 1", "cue_type" => "lighting", "description" => "Moonlight up."})
    second = cue_fixture(scene, %{"cue_number" => "SND 1", "cue_type" => "sound", "description" => "Wind bed in."})
    third = cue_fixture(second_scene, %{"cue_number" => "LX 2", "cue_type" => "lighting", "description" => "Court special."})

    {:ok,
     conn: log_in_user(build_conn(), admin_fixture()),
     cue_sheet: cue_sheet,
     cues: [first, second, third]}
  end

  test "starts standing by on the first cue", %{conn: conn, cue_sheet: cue_sheet, cues: [first | _]} do
    {:ok, _view, html} = live(conn, ~p"/cue-sheets/#{cue_sheet.id}/run")

    assert html =~ "Standing by"
    assert html =~ first.cue_number
    assert html =~ "cue 0 of 3"
    assert html =~ "Run"
  end

  test "GO advances the current cue and updates the standby", %{conn: conn, cue_sheet: cue_sheet, cues: [first, second | _]} do
    {:ok, view, _html} = live(conn, ~p"/cue-sheets/#{cue_sheet.id}/run")

    html = view |> element("#run-go") |> render_click()

    assert html =~ "Now"
    assert html =~ first.description
    assert html =~ second.cue_number
    assert html =~ "cue 1 of 3"

    Process.sleep(@gap)
    html = view |> element("#run-go") |> render_click()

    assert html =~ second.description
    assert html =~ "cue 2 of 3"
  end

  test "space and enter fire GO, and one double event only advances once", %{conn: conn, cue_sheet: cue_sheet, cues: [first | _]} do
    {:ok, view, _html} = live(conn, ~p"/cue-sheets/#{cue_sheet.id}/run")

    html = render_hook(view, "key", %{"key" => " "})
    assert html =~ first.description
    assert html =~ "cue 1 of 3"

    # A second event arriving immediately (the browser fires keydown and click)
    # must not advance again.
    html = render_hook(view, "key", %{"key" => "Enter"})
    assert html =~ "cue 1 of 3"

    Process.sleep(@gap)
    html = render_hook(view, "key", %{"key" => "Enter"})
    assert html =~ "cue 2 of 3"

    # Unrelated keys do nothing.
    assert render_hook(view, "key", %{"key" => "a"}) =~ "cue 2 of 3"
  end

  test "back steps the run backwards", %{conn: conn, cue_sheet: cue_sheet, cues: [first, second | _]} do
    {:ok, view, _html} = live(conn, ~p"/cue-sheets/#{cue_sheet.id}/run")

    view |> element("#run-go") |> render_click()
    Process.sleep(@gap)
    html = view |> element("#run-go") |> render_click()
    assert html =~ second.description

    Process.sleep(@gap)
    html = view |> element("button[phx-click='back']") |> render_click()

    assert html =~ first.description
    assert html =~ "cue 1 of 3"
  end

  test "ending the run shows the summary with the final cue and elapsed time", %{conn: conn, cue_sheet: cue_sheet, cues: cues} do
    {:ok, view, _html} = live(conn, ~p"/cue-sheets/#{cue_sheet.id}/run")

    view |> element("#run-go") |> render_click()

    for _ <- 1..(length(cues) - 1) do
      Process.sleep(@gap)
      view |> element("#run-go") |> render_click()
    end

    assert render(view) =~ "That was the last cue"

    Process.sleep(@gap)
    html = view |> element("button[phx-click='end_run']") |> render_click()

    assert html =~ "Run summary"
    assert html =~ "Cues fired"
    assert html =~ List.last(cues).cue_number
    assert html =~ "Elapsed run time"
    assert html =~ "Operator"

    # A new run resets the sheet.
    Process.sleep(@gap)
    html = view |> element("button[phx-click='restart']") |> render_click()
    assert html =~ "Standing by"
    assert html =~ "cue 0 of 3"
  end

  test "a cue sheet with no cues sends the operator to the editor", %{conn: conn} do
    empty_sheet = cue_sheet_fixture(production_fixture(), %{"name" => "Empty sheet"})

    {:ok, _view, html} = live(conn, ~p"/cue-sheets/#{empty_sheet.id}/run")

    assert html =~ "no cues to run"
    assert html =~ "Open the editor"
  end

  test "an unknown cue sheet redirects to the production list", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/productions"}}} =
             live(conn, ~p"/cue-sheets/#{Ecto.UUID.generate()}/run")
  end
end
