defmodule Stagehand.PropsTest do
  use Stagehand.DataCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.Props

  describe "create_prop/2" do
    test "persists a prop against its production" do
      production = production_fixture()

      assert {:ok, prop} =
               Props.create_prop(production.id, %{
                 "name" => "Fairy crown",
                 "category" => "Costume accessory",
                 "status" => "available",
                 "location" => "Wardrobe rail 3",
                 "quantity" => 2,
                 "notes" => "Snags on the canopy."
               })

      assert prop.production_id == production.id
      assert prop.quantity == 2
      assert [%{id: id}] = Props.list_props(production.id)
      assert id == prop.id
    end

    test "rejects a non-positive quantity and a blank name" do
      production = production_fixture()

      assert {:error, changeset} = Props.create_prop(production.id, %{"name" => "Zero", "quantity" => 0})
      assert {"must be a whole number between 1 and 999", _} = changeset.errors[:quantity]

      assert {:error, negative} = Props.create_prop(production.id, %{"name" => "Neg", "quantity" => -3})
      assert negative.errors[:quantity]

      assert {:error, blank} = Props.create_prop(production.id, %{"name" => ""})
      assert blank.errors[:name]
    end
  end

  describe "list_props/2" do
    test "filters by status and searches name and location case-insensitively" do
      production = production_fixture()
      prop_fixture(production, %{"name" => "Brass hand bell", "status" => "checked_out", "location" => "Rehearsal room"})
      prop_fixture(production, %{"name" => "Wine jug", "status" => "available", "location" => "Props cabinet"})

      assert [%{name: "Brass hand bell"}] = Props.list_props(production.id, status: "checked_out")
      assert [%{name: "Brass hand bell"}] = Props.list_props(production.id, search: "BELL")
      assert [%{name: "Wine jug"}] = Props.list_props(production.id, search: "cabinet")
      assert length(Props.list_props(production.id, search: "nothing here")) == 0
      assert length(Props.list_props(production.id)) == 2
    end

    test "props of other productions are never returned" do
      mine = production_fixture()
      other = production_fixture()
      prop = prop_fixture(mine)

      assert Props.get_prop(mine.id, prop.id)
      assert Props.get_prop(other.id, prop.id) == nil
      assert Props.list_props(other.id) == []
    end
  end

  describe "status handling" do
    test "set_status moves a prop through available and checked out" do
      production = production_fixture()
      prop = prop_fixture(production)

      assert {:ok, checked_out} = Props.set_status(prop, "checked_out")
      assert checked_out.status == "checked_out"

      assert {:ok, returned} = Props.set_status(checked_out, "available")
      assert returned.status == "available"
    end

    test "status_counts always reports every status" do
      production = production_fixture()
      prop_fixture(production, %{"status" => "available", "quantity" => 3})
      prop_fixture(production, %{"status" => "checked_out"})
      prop_fixture(production, %{"status" => "lost"})

      counts = Props.status_counts(production.id)

      assert counts["available"] == 1
      assert counts["checked_out"] == 1
      assert counts["lost"] == 1
      assert counts["damaged"] == 0
      assert Props.total_quantity(production.id) == 5
    end

    test "global_status_counts and total_all_quantity cover every production" do
      prop_fixture(production_fixture(), %{"quantity" => 4})
      prop_fixture(production_fixture(), %{"status" => "damaged"})

      assert Props.total_all_quantity() == 5
      assert Props.global_status_counts()["available"] == 1
      assert Props.global_status_counts()["damaged"] == 1
    end
  end

  describe "delete_prop/1" do
    test "removes the row" do
      production = production_fixture()
      prop = prop_fixture(production)

      assert {:ok, _} = Props.delete_prop(prop)
      assert Props.list_props(production.id) == []
    end
  end
end
