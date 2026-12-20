defmodule Stagehand.Props.Prop do
  @moduledoc "A physical prop tracked for one production."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  @statuses ~w(available checked_out lost damaged)

  @categories [
    {"Hand prop", "Hand prop"},
    {"Set dressing", "Set dressing"},
    {"Furniture", "Furniture"},
    {"Costume accessory", "Costume accessory"},
    {"Practical", "Practical"},
    {"Weapon", "Weapon"},
    {"Consumable", "Consumable"}
  ]

  schema "props" do
    field :name, :string
    field :category, :string, default: "Hand prop"
    field :status, :string, default: "available"
    field :location, :string
    field :quantity, :integer, default: 1
    field :notes, :string

    belongs_to :production, Stagehand.Productions.Production

    timestamps(type: :utc_datetime)
  end

  def statuses, do: @statuses

  def status_options do
    [
      {"Available", "available"},
      {"Checked out", "checked_out"},
      {"Lost", "lost"},
      {"Damaged", "damaged"}
    ]
  end

  def status_label("available"), do: "Available"
  def status_label("checked_out"), do: "Checked out"
  def status_label("lost"), do: "Lost"
  def status_label("damaged"), do: "Damaged"
  def status_label(other), do: other

  def category_options, do: @categories

  def changeset(prop, attrs) do
    prop
    |> cast(attrs, [:name, :category, :status, :location, :quantity, :notes, :production_id])
    |> validate_required([:name, :category, :status, :quantity, :production_id])
    |> validate_length(:name, min: 2, max: 120)
    |> validate_inclusion(:status, @statuses)
    |> validate_inclusion(:category, Enum.map(@categories, &elem(&1, 1)))
    |> validate_number(:quantity,
      greater_than_or_equal_to: 1,
      less_than_or_equal_to: 999,
      message: "must be a whole number between 1 and 999"
    )
    |> validate_length(:location, max: 120)
    |> validate_length(:notes, max: 1_000)
  end
end
