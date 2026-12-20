defmodule Stagehand.ProductionsTest do
  use Stagehand.DataCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.Productions
  alias Stagehand.Productions.Production

  describe "create_production/1" do
    test "persists title, venue, dates and status" do
      attrs = %{
        "title" => "A Midsummer Night's Dream",
        "playwright" => "William Shakespeare",
        "venue" => "The Lantern Theatre",
        "start_date" => "2026-05-01",
        "end_date" => "2026-05-30",
        "status" => "rehearsing",
        "description" => "The season opener."
      }

      assert {:ok, %Production{} = production} = Productions.create_production(attrs)
      assert production.title == "A Midsummer Night's Dream"
      assert production.venue == "The Lantern Theatre"
      assert production.status == "rehearsing"
      assert production.start_date == ~D[2026-05-01]
      assert production.end_date == ~D[2026-05-30]
      assert [%Production{}] = Productions.list_productions()
    end

    test "requires a title, venue and both dates" do
      assert {:error, changeset} = Productions.create_production(%{"title" => "  ", "venue" => ""})
      assert changeset.errors[:title]
      assert changeset.errors[:venue]
      assert changeset.errors[:start_date]
      assert changeset.errors[:end_date]
    end

    test "closing night cannot precede opening night" do
      assert {:error, changeset} =
               Productions.create_production(%{
                 "title" => "Backwards Show",
                 "venue" => "The Test Theatre",
                 "start_date" => "2026-06-10",
                 "end_date" => "2026-06-01"
               })

      assert {"must be on or after the opening date", _} = changeset.errors[:end_date]
    end

    test "rejects an unknown status" do
      assert {:error, changeset} =
               Productions.create_production(%{
                 "title" => "Odd Status",
                 "venue" => "The Test Theatre",
                 "start_date" => "2026-06-01",
                 "end_date" => "2026-06-10",
                 "status" => "on-tour"
               })

      assert changeset.errors[:status]
    end
  end

  describe "list_productions/1" do
    test "filters by status and searches title, playwright and venue" do
      rehearsing = production_fixture(%{"title" => "Blood Wedding", "status" => "rehearsing"})
      planning = production_fixture(%{"title" => "The Glass Menagerie", "status" => "planning"})

      assert [%{id: id}] = Productions.list_productions(status: "planning")
      assert id == planning.id

      assert [%{id: id}] = Productions.list_productions(search: "blood")
      assert id == rehearsing.id

      assert [%{id: id}] = Productions.list_productions(search: "GLASS")
      assert id == planning.id
    end
  end

  describe "update and archive" do
    test "archive flips the status to closed" do
      production = production_fixture()

      assert {:ok, archived} = Productions.archive_production(production)
      assert archived.status == "closed"
    end
  end

  describe "roster" do
    test "adds a cast member with role and character, and rejects duplicates" do
      production = production_fixture()
      user = user_fixture()

      assert {:ok, member} =
               Productions.add_member(production.id, user.id, "Actor", "Hermia")

      assert member.role_name == "Actor"
      assert member.character_name == "Hermia"

      assert [%{user: %{id: user_id}}] = Productions.list_members(production.id)
      assert user_id == user.id

      assert {:error, changeset} =
               Productions.add_member(production.id, user.id, "Understudy", nil)

      assert {"is already on this production's roster", _} = changeset.errors[:user_id]
    end

    test "roster_for_user lists the productions one person is on" do
      production = production_fixture()
      user = user_fixture()
      {:ok, _member} = Productions.add_member(production.id, user.id, "Actor", "Puck")

      assert [%{production: %{id: id}}] = Productions.roster_for_user(user.id)
      assert id == production.id
      assert Productions.roster_for_user(user_fixture().id) == []
    end
  end

  describe "delete_production/1" do
    test "removes props, cue sheets, scenes, cues, rehearsals, call times and roster rows" do
      production = production_fixture()
      user = user_fixture()
      {:ok, _member} = Productions.add_member(production.id, user.id, "Actor", nil)
      prop = prop_fixture(production)
      cue_sheet = cue_sheet_fixture(production)
      scene = scene_fixture(cue_sheet)
      cue = cue_fixture(scene)
      rehearsal = rehearsal_fixture(production)
      call_time = call_time_fixture(rehearsal, user)

      assert {:ok, _} = Productions.delete_production(production)

      refute Repo.get(Stagehand.Props.Prop, prop.id)
      refute Repo.get(Stagehand.CueSheets.CueSheet, cue_sheet.id)
      refute Repo.get(Stagehand.CueSheets.Scene, scene.id)
      refute Repo.get(Stagehand.CueSheets.Cue, cue.id)
      refute Repo.get(Stagehand.Rehearsals.Rehearsal, rehearsal.id)
      refute Repo.get(Stagehand.Rehearsals.CallTime, call_time.id)
      assert Productions.list_members(production.id) == []
    end
  end
end
