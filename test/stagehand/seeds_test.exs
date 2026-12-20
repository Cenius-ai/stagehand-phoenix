defmodule Stagehand.SeedsTest do
  use Stagehand.DataCase, async: false

  alias Stagehand.{Accounts, CueSheets, Productions, Props, Rehearsals, Seeds}

  describe "run/0" do
    test "creates the standard demo accounts, both roles, able to sign in" do
      Seeds.run()

      admin = Accounts.get_user_by_email("cenius@cenius.ai")
      assert %{role: "admin", name: "Cenius Rookwood"} = admin
      assert {:ok, ^admin} = Accounts.authenticate("cenius@cenius.ai", "cenius")

      cast = Accounts.get_user_by_email("nadia@stagehand.dev")
      assert %{role: "cast"} = cast
      assert {:ok, ^cast} = Accounts.authenticate("nadia@stagehand.dev", "stagehand")

      assert Accounts.get_user_by_email("cenius@cenius.ai").password_hash != "cenius"
    end

    test "fills every screen with data" do
      Seeds.run()

      productions = Productions.list_productions()
      assert length(productions) >= 3

      dream = Enum.find(productions, &(&1.title == "A Midsummer Night's Dream"))
      assert dream

      assert length(Props.list_props(dream.id)) >= 10
      assert Props.global_status_counts()["checked_out"] > 0
      assert Props.global_status_counts()["damaged"] > 0

      cue_sheets = CueSheets.list_cue_sheets(dream.id)
      assert length(cue_sheets) == 2
      act_one = Enum.find(cue_sheets, &(&1.name == "Act One"))
      assert act_one.scene_count >= 4
      assert act_one.cue_count >= 10

      assert length(Productions.list_members(dream.id)) >= 8

      rehearsals = Rehearsals.list_rehearsals(dream.id)
      assert length(rehearsals) >= 5
      assert Enum.all?(rehearsals, &(&1.call_count > 0))

      assert Rehearsals.list_upcoming_rehearsals(20) != []

      # Cast members can see their own calls.
      nadia = Accounts.get_user_by_email("nadia@stagehand.dev")
      assert length(Rehearsals.list_calls_for_user(nadia.id)) > 0

      # The demo stage manager has their own calls too.
      cenius = Accounts.get_user_by_email("cenius@cenius.ai")
      assert length(Rehearsals.list_calls_for_user(cenius.id)) > 0
    end

    test "is idempotent — running it twice adds nothing" do
      Seeds.run()

      counts = table_counts()
      Seeds.run()

      assert table_counts() == counts
    end

    test "run_if_empty/0 seeds once and then leaves the data alone" do
      assert :ok = Seeds.run_if_empty()
      assert length(Productions.list_productions()) >= 3

      counts = table_counts()
      assert :ok = Seeds.run_if_empty()
      assert table_counts() == counts
    end
  end

  defp table_counts do
    %{
      users: Repo.aggregate(Stagehand.Accounts.User, :count),
      productions: Repo.aggregate(Stagehand.Productions.Production, :count),
      members: Repo.aggregate(Stagehand.Productions.ProductionMember, :count),
      props: Repo.aggregate(Stagehand.Props.Prop, :count),
      cue_sheets: Repo.aggregate(Stagehand.CueSheets.CueSheet, :count),
      scenes: Repo.aggregate(Stagehand.CueSheets.Scene, :count),
      cues: Repo.aggregate(Stagehand.CueSheets.Cue, :count),
      rehearsals: Repo.aggregate(Stagehand.Rehearsals.Rehearsal, :count),
      call_times: Repo.aggregate(Stagehand.Rehearsals.CallTime, :count)
    }
  end
end
