defmodule Stagehand.CueSheets.CueSheet do
  @moduledoc "A named cue sheet (typically one per act or department run) for a production."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "cue_sheets" do
    field :name, :string
    field :description, :string
    field :position, :integer, default: 0
    # filled by Stagehand.CueSheets.list_cue_sheets/1 for list screens
    field :cue_count, :integer, virtual: true, default: 0
    field :scene_count, :integer, virtual: true, default: 0

    belongs_to :production, Stagehand.Productions.Production
    has_many :scenes, Stagehand.CueSheets.Scene

    timestamps(type: :utc_datetime)
  end

  def changeset(cue_sheet, attrs) do
    cue_sheet
    |> cast(attrs, [:name, :description, :position, :production_id])
    |> validate_required([:name, :production_id])
    |> validate_length(:name, min: 2, max: 120)
    |> validate_length(:description, max: 1_000)
  end
end
