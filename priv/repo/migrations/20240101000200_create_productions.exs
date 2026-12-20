defmodule Stagehand.Repo.Migrations.CreateProductions do
  use Ecto.Migration

  def change do
    create table(:productions, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :title, :string, null: false
      add :playwright, :string
      add :venue, :string, null: false
      add :start_date, :date, null: false
      add :end_date, :date, null: false
      add :status, :string, null: false, default: "planning"
      add :description, :text

      timestamps(type: :utc_datetime)
    end

    create index(:productions, [:status])
    create index(:productions, [:start_date])
  end
end
