defmodule StagehandWeb.RehearsalLiveTest do
  @moduledoc "The call sheet: scheduling, per-member call times, and the validation around them."

  use StagehandWeb.ConnCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.{Productions, Rehearsals}

  setup do
    production = production_fixture()
    nadia = user_fixture(%{"name" => "Nadia Okonkwo"})
    tomas = user_fixture(%{"name" => "Tomas Beltran"})
    {:ok, _} = Productions.add_member(production.id, nadia.id, "Actor", "Hermia")
    {:ok, _} = Productions.add_member(production.id, tomas.id, "Actor", "Lysander")

    {:ok,
     conn: log_in_user(build_conn(), admin_fixture()),
     production: production,
     nadia: nadia,
     tomas: tomas}
  end

  test "an empty rehearsal list invites the first rehearsal", ctx do
    {:ok, _view, html} = live(ctx.conn, ~p"/productions/#{ctx.production.id}/rehearsals")

    assert html =~ "No rehearsals scheduled"
    assert html =~ "Schedule the first rehearsal"
  end

  test "schedules a rehearsal and lands on its call sheet", ctx do
    {:ok, view, _html} = live(ctx.conn, ~p"/productions/#{ctx.production.id}/rehearsals/new")

    assert {:ok, _view, html} =
             view
             |> form("#rehearsal-form", %{
               "rehearsal" => %{
                 "date" => Date.to_iso8601(Date.add(Date.utc_today(), 4)),
                 "start_time" => "18:30",
                 "end_time" => "21:30",
                 "location" => "Rehearsal Room 2",
                 "notes" => "Lovers' quarrel."
               }
             })
             |> render_submit()
             |> follow_redirect(ctx.conn)

    assert html =~ "Call sheet"
    assert html =~ "Rehearsal Room 2"

    assert [rehearsal] = Rehearsals.list_rehearsals(ctx.production.id)
    assert rehearsal.location == "Rehearsal Room 2"
  end

  test "rejects a rehearsal that ends before it starts", ctx do
    {:ok, view, _html} = live(ctx.conn, ~p"/productions/#{ctx.production.id}/rehearsals/new")

    html =
      view
      |> form("#rehearsal-form", %{
        "rehearsal" => %{
          "date" => Date.to_iso8601(Date.utc_today()),
          "start_time" => "19:00",
          "end_time" => "18:00",
          "location" => "Rehearsal Room 1"
        }
      })
      |> render_submit()

    assert html =~ "must be after the start time"
    assert Rehearsals.list_rehearsals(ctx.production.id) == []
  end

  test "sets a call time per cast member, which then renders and persists", ctx do
    rehearsal = rehearsal_fixture(ctx.production)
    {:ok, view, _html} = live(ctx.conn, ~p"/rehearsals/#{rehearsal.id}/call-times")

    html =
      view
      |> form("#call-time-form", %{
        "call_time" => %{
          "user_id" => ctx.nadia.id,
          "call_time" => "18:00",
          "notes" => "Fight call first"
        }
      })
      |> render_submit()

    assert html =~ "Nadia Okonkwo"
    assert html =~ "Fight call first"
    assert html =~ "Actor"

    # A fresh mount proves it survived.
    {:ok, _view, reloaded} = live(ctx.conn, ~p"/rehearsals/#{rehearsal.id}/call-times")
    assert reloaded =~ "Nadia Okonkwo"

    assert [call] = Rehearsals.list_call_times(rehearsal.id)
    assert call.user_id == ctx.nadia.id
    assert call.call_time == ~T[18:00:00]

    # The member is no longer offered, and the roster person is listed as called.
    refute reloaded =~ "Everyone on the roster already has a call time"
  end

  test "removes a call time", ctx do
    rehearsal = rehearsal_fixture(ctx.production)
    call_time = call_time_fixture(rehearsal, ctx.tomas)

    {:ok, view, _html} = live(ctx.conn, ~p"/rehearsals/#{rehearsal.id}/call-times")

    html =
      view
      |> element("button[phx-click='delete_call_time'][phx-value-id='#{call_time.id}']")
      |> render_click()

    assert html =~ "Call time removed"
    assert Rehearsals.list_call_times(rehearsal.id) == []
  end

  test "edits the rehearsal block from the call sheet", ctx do
    rehearsal = rehearsal_fixture(ctx.production)
    {:ok, view, _html} = live(ctx.conn, ~p"/rehearsals/#{rehearsal.id}/call-times")

    view |> element("button[phx-click='start_edit']") |> render_click()

    html =
      view
      |> form("#rehearsal-edit-form", %{
        "rehearsal" => %{
          "date" => Date.to_iso8601(rehearsal.date),
          "start_time" => "17:00",
          "end_time" => "18:00",
          "location" => "Main House",
          "notes" => "Moved to the stage."
        }
      })
      |> render_submit()

    assert html =~ "Rehearsal updated"
    assert html =~ "Main House"
    assert Rehearsals.get_rehearsal(rehearsal.id).location == "Main House"
  end

  test "the cast view shows only the signed-in person's own calls", ctx do
    rehearsal = rehearsal_fixture(ctx.production, %{"notes" => "Lovers' quarrel"})
    call_time_fixture(rehearsal, ctx.nadia, %{"call_time" => "18:00"})
    call_time_fixture(rehearsal, ctx.tomas, %{"call_time" => "17:00"})

    conn = log_in_user(build_conn(), ctx.nadia)
    {:ok, _view, html} = live(conn, ~p"/my/calls")

    assert html =~ "Call sheet for Nadia Okonkwo"
    assert html =~ "18:00"
    refute html =~ "Tomas Beltran"
    refute html =~ "17:00"
  end

  test "a cast member with no calls sees the empty state", ctx do
    conn = log_in_user(build_conn(), ctx.tomas)
    {:ok, _view, html} = live(conn, ~p"/my/calls")

    assert html =~ "No call times on the books"
    assert html =~ "contact the stage manager"
  end
end
