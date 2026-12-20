defmodule Stagehand.RehearsalsTest do
  use Stagehand.DataCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.{Productions, Rehearsals}

  describe "create_rehearsal/2" do
    test "persists the block and assigns call times per member" do
      production = production_fixture()
      nadia = user_fixture(%{"name" => "Nadia Okonkwo"})
      tomas = user_fixture(%{"name" => "Tomás Beltrán"})
      {:ok, _} = Productions.add_member(production.id, nadia.id, "Actor", "Hermia")
      {:ok, _} = Productions.add_member(production.id, tomas.id, "Actor", "Lysander")

      rehearsal = rehearsal_fixture(production, %{"location" => "Rehearsal Room 2"})
      call_time_fixture(rehearsal, nadia, %{"call_time" => "18:00", "notes" => "Fight call"})
      call_time_fixture(rehearsal, tomas, %{"call_time" => "17:45"})

      calls = Rehearsals.list_call_times(rehearsal.id)
      assert Enum.map(calls, & &1.user.name) == ["Tomás Beltrán", "Nadia Okonkwo"]
      assert Enum.map(calls, &format_time(&1.call_time)) == ["17:45", "18:00"]
      assert Enum.find(calls, &(&1.user_id == nadia.id)).notes == "Fight call"
    end

    test "rejects an end time that is not after the start time" do
      production = production_fixture()

      assert {:error, changeset} =
               Rehearsals.create_rehearsal(production.id, %{
                 "date" => Date.to_iso8601(Date.utc_today()),
                 "start_time" => "19:00",
                 "end_time" => "18:00",
                 "location" => "Rehearsal Room 1"
               })

      assert {"must be after the start time", _} = changeset.errors[:end_time]
    end

    test "requires a date, times and location" do
      assert {:error, changeset} = Rehearsals.create_rehearsal(production_fixture().id, %{})
      assert changeset.errors[:date]
      assert changeset.errors[:start_time]
      assert changeset.errors[:end_time]
      assert changeset.errors[:location]
    end
  end

  describe "call times" do
    test "one call time per person per rehearsal" do
      rehearsal = rehearsal_fixture(production_fixture())
      user = user_fixture()

      assert {:ok, _} = Rehearsals.create_call_time(rehearsal.id, user.id, ~T[18:00:00], nil)

      assert {:error, changeset} = Rehearsals.create_call_time(rehearsal.id, user.id, ~T[18:30:00], nil)
      assert {"already has a call time for this rehearsal", _} = changeset.errors[:user_id]
    end

    test "a call time can be edited and deleted" do
      rehearsal = rehearsal_fixture(production_fixture())
      user = user_fixture()
      {:ok, call_time} = Rehearsals.create_call_time(rehearsal.id, user.id, ~T[18:00:00], nil)

      assert {:ok, updated} = Rehearsals.update_call_time(call_time, %{"call_time" => "18:15", "notes" => "Warm-up first"})
      assert updated.call_time == ~T[18:15:00]

      assert {:ok, _} = Rehearsals.delete_call_time(updated)
      assert Rehearsals.list_call_times(rehearsal.id) == []
    end
  end

  describe "scoping to one person" do
    test "list_calls_for_user only returns the signed-in person's upcoming calls" do
      production = production_fixture()
      me = user_fixture(%{"name" => "Nadia Okonkwo"})
      other = user_fixture(%{"name" => "Tomás Beltrán"})

      soon = rehearsal_fixture(production, %{"date" => Date.to_iso8601(Date.add(Date.utc_today(), 2))})
      past = rehearsal_fixture(production, %{"date" => Date.to_iso8601(Date.add(Date.utc_today(), -5))})

      call_time_fixture(soon, me, %{"call_time" => "18:00"})
      call_time_fixture(past, me, %{"call_time" => "18:00"})
      call_time_fixture(soon, other, %{"call_time" => "17:00"})

      calls = Rehearsals.list_calls_for_user(me.id)

      assert [call] = calls
      assert call.user_id == me.id
      assert call.rehearsal.id == soon.id
      assert call.rehearsal.production.id == production.id

      assert Rehearsals.next_call_for_user(me.id).id == call.id
      assert [%{user_id: other_id}] = Rehearsals.list_calls_for_user(other.id)
      assert other_id == other.id
    end

    test "someone with no calls gets an empty list" do
      assert Rehearsals.list_calls_for_user(user_fixture().id) == []
      assert Rehearsals.next_call_for_user(user_fixture().id) == nil
    end
  end

  describe "upcoming rehearsals" do
    test "are returned soonest first and only in the future" do
      production = production_fixture()
      past = rehearsal_fixture(production, %{"date" => Date.to_iso8601(Date.add(Date.utc_today(), -1))})
      later = rehearsal_fixture(production, %{"date" => Date.to_iso8601(Date.add(Date.utc_today(), 9))})
      sooner = rehearsal_fixture(production, %{"date" => Date.to_iso8601(Date.add(Date.utc_today(), 2))})

      ids = Rehearsals.upcoming_rehearsals(production.id) |> Enum.map(& &1.id)

      assert ids == [sooner.id, later.id]
      refute past.id in ids
      assert length(Rehearsals.list_upcoming_rehearsals(10)) == 2
    end
  end

  describe "delete_rehearsal/1" do
    test "removes its call times" do
      rehearsal = rehearsal_fixture(production_fixture())
      {:ok, call_time} = Rehearsals.create_call_time(rehearsal.id, user_fixture().id, ~T[18:00:00], nil)

      assert {:ok, _} = Rehearsals.delete_rehearsal(rehearsal)
      refute Repo.get(Stagehand.Rehearsals.Rehearsal, rehearsal.id)
      refute Repo.get(Stagehand.Rehearsals.CallTime, call_time.id)
    end
  end

  defp format_time(%Time{} = time), do: Calendar.strftime(time, "%H:%M")
end
