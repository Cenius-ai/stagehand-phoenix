defmodule Stagehand.CueSheets do
  @moduledoc """
  Cue sheets, their scenes and cues. Cues are ordered by scene position then cue
  position; the run mode consumes `ordered_cues/1`.
  """

  import Ecto.Query

  alias Stagehand.CueSheets.{Cue, CueSheet, Scene}
  alias Stagehand.Repo

  ## Cue sheets

  def list_cue_sheets(production_id) do
    CueSheet
    |> where([cs], cs.production_id == ^production_id)
    |> order_by([cs], asc: cs.position, asc: cs.name)
    |> Repo.all()
    |> with_counts()
  end

  def get_cue_sheet(id) when is_binary(id), do: Repo.get(CueSheet, id)
  def get_cue_sheet(_), do: nil

  @doc "A cue sheet with its scenes and cues loaded and ordered, ready to render."
  def get_cue_sheet_with_scenes(id) do
    case get_cue_sheet(id) do
      nil ->
        nil

      sheet ->
        cues = list_cues_for_sheet(sheet.id)

        scenes =
          sheet.id
          |> list_scenes()
          |> Enum.map(fn scene ->
            %{scene | cues: Enum.filter(cues, &(&1.scene_id == scene.id))}
          end)

        %{sheet | scenes: scenes}
    end
  end

  def change_cue_sheet(%CueSheet{} = cue_sheet, attrs \\ %{}) do
    CueSheet.changeset(cue_sheet, attrs)
  end

  def create_cue_sheet(production_id, attrs) do
    %CueSheet{production_id: production_id, position: next_sheet_position(production_id)}
    |> CueSheet.changeset(attrs)
    |> Repo.insert()
  end

  def update_cue_sheet(%CueSheet{} = cue_sheet, attrs) do
    cue_sheet
    |> CueSheet.changeset(attrs)
    |> Repo.update()
  end

  def delete_cue_sheet(%CueSheet{} = cue_sheet) do
    Repo.transaction(fn ->
      scene_ids = Repo.all(from s in Scene, where: s.cue_sheet_id == ^cue_sheet.id, select: s.id)
      cue_ids = Repo.all(from c in Cue, where: c.scene_id in ^scene_ids, select: c.id)

      Repo.delete_all(from c in Cue, where: c.id in ^cue_ids)
      Repo.delete_all(from s in Scene, where: s.id in ^scene_ids)
      Repo.delete!(cue_sheet)
    end)
  end

  def cue_count(%CueSheet{id: id}), do: cue_count(id)

  def cue_count(cue_sheet_id) do
    Cue
    |> join(:inner, [c], s in Scene, on: c.scene_id == s.id)
    |> where([c, s], s.cue_sheet_id == ^cue_sheet_id)
    |> select([c, s], count(c.id))
    |> Repo.one()
  end

  defp with_counts(sheets) do
    counts =
      Cue
      |> join(:inner, [c], s in Scene, on: c.scene_id == s.id)
      |> group_by([c, s], s.cue_sheet_id)
      |> select([c, s], {s.cue_sheet_id, count(c.id)})
      |> Repo.all()
      |> Map.new()

    Enum.map(sheets, fn sheet ->
      scenes = list_scenes(sheet.id)

      %{sheet | scenes: scenes}
      |> Map.put(:cue_count, Map.get(counts, sheet.id, 0))
      |> Map.put(:scene_count, length(scenes))
    end)
  end

  defp next_sheet_position(production_id) do
    CueSheet
    |> where([cs], cs.production_id == ^production_id)
    |> select([cs], coalesce(max(cs.position), 0))
    |> Repo.one()
    |> Kernel.+(1)
  end

  ## Scenes

  def list_scenes(cue_sheet_id) do
    Scene
    |> where([s], s.cue_sheet_id == ^cue_sheet_id)
    |> order_by([s], asc: s.position, asc: s.number)
    |> Repo.all()
  end

  def get_scene(id) when is_binary(id), do: Repo.get(Scene, id)
  def get_scene(_), do: nil

  def get_scene_with_cues(id) do
    case get_scene(id) do
      nil -> nil
      scene -> %{scene | cues: list_cues(scene.id)}
    end
  end

  def change_scene(%Scene{} = scene, attrs \\ %{}), do: Scene.changeset(scene, attrs)

  def create_scene(cue_sheet_id, attrs) do
    %Scene{cue_sheet_id: cue_sheet_id, position: next_scene_position(cue_sheet_id)}
    |> Scene.changeset(attrs)
    |> Repo.insert()
  end

  def update_scene(%Scene{} = scene, attrs) do
    scene
    |> Scene.changeset(attrs)
    |> Repo.update()
  end

  def delete_scene(%Scene{} = scene) do
    Repo.transaction(fn ->
      cue_ids = Repo.all(from c in Cue, where: c.scene_id == ^scene.id, select: c.id)
      Repo.delete_all(from c in Cue, where: c.id in ^cue_ids)
      Repo.delete!(scene)
    end)
  end

  defp next_scene_position(cue_sheet_id) do
    Scene
    |> where([s], s.cue_sheet_id == ^cue_sheet_id)
    |> select([s], coalesce(max(s.position), 0))
    |> Repo.one()
    |> Kernel.+(1)
  end

  ## Cues

  def list_cues(scene_id) do
    Cue
    |> where([c], c.scene_id == ^scene_id)
    |> order_by([c], asc: c.position, asc: c.cue_number)
    |> Repo.all()
  end

  def list_cues_for_sheet(cue_sheet_id) do
    Cue
    |> join(:inner, [c], s in Scene, on: c.scene_id == s.id)
    |> where([c, s], s.cue_sheet_id == ^cue_sheet_id)
    |> order_by([c, s], asc: s.position, asc: c.position)
    |> Repo.all()
  end

  def get_cue(id) when is_binary(id), do: Repo.get(Cue, id)
  def get_cue(_), do: nil

  def change_cue(%Cue{} = cue, attrs \\ %{}), do: Cue.changeset(cue, attrs)

  def create_cue(scene_id, attrs) do
    %Cue{scene_id: scene_id, position: next_cue_position(scene_id)}
    |> Cue.changeset(attrs)
    |> Repo.insert()
  end

  def update_cue(%Cue{} = cue, attrs) do
    cue
    |> Cue.changeset(attrs)
    |> Repo.update()
  end

  def delete_cue(%Cue{} = cue), do: Repo.delete(cue)

  defp next_cue_position(scene_id) do
    Cue
    |> where([c], c.scene_id == ^scene_id)
    |> select([c], coalesce(max(c.position), 0))
    |> Repo.one()
    |> Kernel.+(1)
  end

  @doc """
  Every cue of a cue sheet in running order, each annotated with its scene number
  and title — the sequence the GO operator advances through.
  """
  def ordered_cues(%CueSheet{} = cue_sheet) do
    cues = list_cues_for_sheet(cue_sheet.id)
    scenes = list_scenes(cue_sheet.id) |> Map.new(&{&1.id, &1})

    Enum.map(cues, fn cue ->
      scene = Map.get(scenes, cue.scene_id)
      %{cue | scene: scene}
    end)
  end

  @doc "Cue sheets across all productions, newest first (dashboard)."
  def list_recent_cue_sheets(limit \\ 6) do
    CueSheet
    |> join(:inner, [cs], p in assoc(cs, :production))
    |> preload([cs, p], production: p)
    |> order_by([cs, p], desc: cs.inserted_at)
    |> limit(^limit)
    |> Repo.all()
    |> with_counts()
  end

  @doc "Total number of cues written across all productions."
  def total_cues do
    Cue |> select([c], count(c.id)) |> Repo.one()
  end

  @doc "Number of sheets, scenes and cues for a production (dashboard summary)."
  def summary(production_id) do
    sheets = list_cue_sheets(production_id)
    cues = sheets |> Enum.map(& &1.cue_count) |> Enum.sum()

    %{sheets: length(sheets), scenes: sheets |> Enum.map(& &1.scene_count) |> Enum.sum(), cues: cues}
  end
end
