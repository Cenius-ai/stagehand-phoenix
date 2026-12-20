defmodule Stagehand.CueSheetsTest do
  use Stagehand.DataCase, async: false

  import Stagehand.Fixtures

  alias Stagehand.CueSheets

  describe "cue sheets, scenes and cues" do
    test "persists scenes and lighting/sound cues in running order" do
      production = production_fixture()
      cue_sheet = cue_sheet_fixture(production, %{"name" => "Act One"})
      scene_one = scene_fixture(cue_sheet, %{"number" => "1", "title" => "The wood"})
      scene_two = scene_fixture(cue_sheet, %{"number" => "2", "title" => "The bower"})

      cue_lx = cue_fixture(scene_one, %{"cue_number" => "LX 1", "cue_type" => "lighting"})
      cue_snd = cue_fixture(scene_one, %{"cue_number" => "SND 1", "cue_type" => "sound"})
      cue_two = cue_fixture(scene_two, %{"cue_number" => "LX 2", "cue_type" => "lighting"})

      loaded = CueSheets.get_cue_sheet_with_scenes(cue_sheet.id)

      assert [first_scene, second_scene] = loaded.scenes
      assert first_scene.id == scene_one.id
      assert second_scene.id == scene_two.id
      assert Enum.map(first_scene.cues, & &1.id) == [cue_lx.id, cue_snd.id]

      ordered = CueSheets.ordered_cues(loaded)
      assert Enum.map(ordered, & &1.cue_number) == ["LX 1", "SND 1", "LX 2"]
      assert Enum.map(ordered, & &1.id) == [cue_lx.id, cue_snd.id, cue_two.id]
      assert hd(ordered).scene.number == "1"

      assert CueSheets.cue_count(cue_sheet.id) == 3
      assert CueSheets.summary(production.id) == %{sheets: 1, scenes: 2, cues: 3}
    end

    test "rejects an unknown cue type and a missing cue number" do
      scene = scene_fixture(cue_sheet_fixture(production_fixture()))

      assert {:error, changeset} =
               CueSheets.create_cue(scene.id, %{
                 "cue_number" => "X 1",
                 "cue_type" => "hologram",
                 "description" => "Not a real cue type"
               })

      assert {"must be lighting or sound", _} = changeset.errors[:cue_type]

      assert {:error, blank} = CueSheets.create_cue(scene.id, %{"cue_number" => "", "cue_type" => "sound"})
      assert blank.errors[:cue_number]
      assert blank.errors[:description]
    end

    test "scenes require a number and a title" do
      cue_sheet = cue_sheet_fixture(production_fixture())

      assert {:error, changeset} = CueSheets.create_scene(cue_sheet.id, %{"number" => "", "title" => ""})
      assert changeset.errors[:number]
      assert changeset.errors[:title]
    end

    test "positions keep new scenes and cues at the end of the running order" do
      cue_sheet = cue_sheet_fixture(production_fixture(), %{"name" => "First"})
      second = cue_sheet_fixture(production_fixture(), %{"name" => "Second"})
      assert second.position == 1

      scene = scene_fixture(cue_sheet)
      cue_fixture(scene, %{"cue_number" => "LX 1"})
      cue_fixture(scene, %{"cue_number" => "LX 2"})

      positions = CueSheets.list_cues(scene.id) |> Enum.map(& &1.position)
      assert positions == [1, 2]
    end
  end

  describe "update and delete" do
    test "updates cue sheet metadata" do
      cue_sheet = cue_sheet_fixture(production_fixture())

      assert {:ok, updated} = CueSheets.update_cue_sheet(cue_sheet, %{"name" => "Renamed sheet"})
      assert updated.name == "Renamed sheet"
    end

    test "deleting a cue sheet removes its scenes and cues" do
      cue_sheet = cue_sheet_fixture(production_fixture())
      scene = scene_fixture(cue_sheet)
      cue = cue_fixture(scene)

      assert {:ok, _} = CueSheets.delete_cue_sheet(cue_sheet)
      refute Repo.get(Stagehand.CueSheets.CueSheet, cue_sheet.id)
      refute Repo.get(Stagehand.CueSheets.Scene, scene.id)
      refute Repo.get(Stagehand.CueSheets.Cue, cue.id)
    end

    test "deleting a scene removes only its cues" do
      cue_sheet = cue_sheet_fixture(production_fixture())
      keep = scene_fixture(cue_sheet, %{"number" => "1"})
      drop = scene_fixture(cue_sheet, %{"number" => "2"})
      kept_cue = cue_fixture(keep)
      dropped_cue = cue_fixture(drop)

      assert {:ok, _} = CueSheets.delete_scene(drop)
      assert Repo.get(Stagehand.CueSheets.Cue, kept_cue.id)
      refute Repo.get(Stagehand.CueSheets.Cue, dropped_cue.id)
    end

    test "a cue can be edited and deleted" do
      cue = cue_fixture(scene_fixture(cue_sheet_fixture(production_fixture())))

      assert {:ok, updated} = CueSheets.update_cue(cue, %{"description" => "Down to 40%"})
      assert updated.description == "Down to 40%"

      assert {:ok, _} = CueSheets.delete_cue(updated)
      refute Repo.get(Stagehand.CueSheets.Cue, cue.id)
    end
  end

  describe "list_cue_sheets/1" do
    test "returns cue sheets with scene and cue counts and never crosses productions" do
      mine = production_fixture()
      other = production_fixture()
      sheet = cue_sheet_fixture(mine)
      scene = scene_fixture(sheet)
      cue_fixture(scene)
      cue_sheet_fixture(other)

      assert [loaded] = CueSheets.list_cue_sheets(mine.id)
      assert loaded.id == sheet.id
      assert loaded.scene_count == 1
      assert loaded.cue_count == 1
      assert length(CueSheets.list_cue_sheets(other.id)) == 1
    end
  end
end
