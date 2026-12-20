defmodule Stagehand.Productions.ProductionMember do
  @moduledoc "A person on a production's roster, with their production role and character."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  @role_names [
    {"Actor", "Actor"},
    {"Understudy", "Understudy"},
    {"Stage Manager", "Stage Manager"},
    {"Assistant Stage Manager", "Assistant Stage Manager"},
    {"Director", "Director"},
    {"Lighting Operator", "Lighting Operator"},
    {"Sound Operator", "Sound Operator"},
    {"Stage Crew", "Stage Crew"},
    {"Wardrobe", "Wardrobe"}
  ]

  schema "production_members" do
    field :role_name, :string, default: "Actor"
    field :character_name, :string

    belongs_to :production, Stagehand.Productions.Production
    belongs_to :user, Stagehand.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def role_name_options, do: @role_names

  def changeset(member, attrs) do
    member
    |> cast(attrs, [:role_name, :character_name, :user_id, :production_id])
    |> validate_required([:role_name, :user_id, :production_id])
    |> validate_inclusion(:role_name, Enum.map(@role_names, &elem(&1, 1)))
    |> validate_length(:character_name, max: 80)
    |> unique_constraint([:production_id, :user_id],
      name: :production_members_production_id_user_id_index,
      match: :suffix,
      error_key: :user_id,
      message: "is already on this production's roster"
    )
  end
end
