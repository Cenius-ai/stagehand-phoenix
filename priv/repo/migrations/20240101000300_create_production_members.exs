defmodule Stagehand.Repo.Migrations.CreateProductionMembers do
  use Ecto.Migration

  def change do
    create table(:production_members, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :role_name, :string, null: false, default: "Actor"
      add :character_name, :string
      add :production_id, references(:productions, type: :binary_id, on_delete: :delete_all),
        null: false

      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:production_members, [:production_id, :user_id],
      name: :production_members_production_id_user_id_index
    )
  end
end
