defmodule Stagehand.CueSheets.Scene do
  @moduledoc "A scene (or musical number) inside a cue sheet; owns its cues."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "scenes" do
    field :number, :string
    field :title, :string
    field :position, :integer, default: 0

    belongs_to :cue_sheet, Stagehand.CueSheets.CueSheet
    has_many :cues, Stagehand.CueSheets.Cue

    timestamps(type: :utc_datetime)
  end

  def changeset(scene, attrs) do
    scene
    |> cast(attrs, [:number, :title, :position, :cue_sheet_id])
    |> validate_required([:number, :title, :cue_sheet_id])
    |> validate_length(:number, min: 1, max: 20)
    |> validate_length(:title, min: 1, max: 120)
  end
end
