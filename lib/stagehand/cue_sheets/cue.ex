defmodule Stagehand.CueSheets.Cue do
  @moduledoc "A single lighting or sound cue inside a scene."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  @cue_types ~w(lighting sound)

  schema "cues" do
    field :cue_number, :string
    field :cue_type, :string, default: "lighting"
    field :description, :string
    field :standby_text, :string
    field :position, :integer, default: 0

    belongs_to :scene, Stagehand.CueSheets.Scene

    timestamps(type: :utc_datetime)
  end

  def cue_types, do: @cue_types

  def type_options do
    [{"Lighting", "lighting"}, {"Sound", "sound"}]
  end

  def type_label("lighting"), do: "Lighting"
  def type_label("sound"), do: "Sound"
  def type_label(other), do: other

  def changeset(cue, attrs) do
    cue
    |> cast(attrs, [:cue_number, :cue_type, :description, :standby_text, :position, :scene_id])
    |> validate_required([:cue_number, :cue_type, :description, :scene_id])
    |> validate_inclusion(:cue_type, @cue_types, message: "must be lighting or sound")
    |> validate_length(:cue_number, min: 1, max: 20)
    |> validate_length(:description, min: 2, max: 500)
    |> validate_length(:standby_text, max: 300)
  end
end
