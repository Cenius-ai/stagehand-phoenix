defmodule Stagehand.Repo.Migrations.CreateRehearsals do
  use Ecto.Migration

  def change do
    create table(:rehearsals, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :date, :date, null: false
      add :start_time, :time, null: false
      add :end_time, :time, null: false
      add :location, :string, null: false
      add :notes, :text
      add :production_id, references(:productions, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime)
    end

    create index(:rehearsals, [:production_id, :date])

    create table(:call_times, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :call_time, :time, null: false
      add :notes, :string
      add :rehearsal_id, references(:rehearsals, type: :binary_id, on_delete: :delete_all),
        null: false

      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:call_times, [:rehearsal_id, :user_id],
      name: :call_times_rehearsal_id_user_id_index
    )

    create index(:call_times, [:user_id])
  end
end
