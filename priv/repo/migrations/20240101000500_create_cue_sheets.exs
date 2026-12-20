defmodule Stagehand.Repo.Migrations.CreateCueSheets do
  use Ecto.Migration

  def change do
    create table(:cue_sheets, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :description, :text
      add :position, :integer, null: false, default: 0
      add :production_id, references(:productions, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime)
    end

    create index(:cue_sheets, [:production_id, :position])

    create table(:scenes, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :number, :string, null: false
      add :title, :string, null: false
      add :position, :integer, null: false, default: 0
      add :cue_sheet_id, references(:cue_sheets, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime)
    end

    create index(:scenes, [:cue_sheet_id, :position])

    create table(:cues, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :cue_number, :string, null: false
      add :cue_type, :string, null: false, default: "lighting"
      add :description, :text, null: false
      add :standby_text, :text
      add :position, :integer, null: false, default: 0
      add :scene_id, references(:scenes, type: :binary_id, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:cues, [:scene_id, :position])
    create index(:cues, [:cue_type])
  end
end
