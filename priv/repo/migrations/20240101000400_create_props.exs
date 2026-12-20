defmodule Stagehand.Repo.Migrations.CreateProps do
  use Ecto.Migration

  def change do
    create table(:props, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :category, :string, null: false, default: "Hand prop"
      add :status, :string, null: false, default: "available"
      add :location, :string
      add :quantity, :integer, null: false, default: 1
      add :notes, :text
      add :production_id, references(:productions, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime)
    end

    create index(:props, [:production_id, :status])
    create index(:props, [:production_id, :category])
  end
end
