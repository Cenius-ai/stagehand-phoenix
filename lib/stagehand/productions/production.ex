defmodule Stagehand.Productions.Production do
  @moduledoc "A production is the workspace that owns props, cue sheets and rehearsals."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  @statuses ~w(planning rehearsing running closed)

  schema "productions" do
    field :title, :string
    field :playwright, :string
    field :venue, :string
    field :start_date, :date
    field :end_date, :date
    field :status, :string, default: "planning"
    field :description, :string

    has_many :production_members, Stagehand.Productions.ProductionMember, on_replace: :delete
    has_many :props, Stagehand.Props.Prop
    has_many :cue_sheets, Stagehand.CueSheets.CueSheet
    has_many :rehearsals, Stagehand.Rehearsals.Rehearsal

    timestamps(type: :utc_datetime)
  end

  def statuses, do: @statuses

  def status_options do
    [
      {"Planning", "planning"},
      {"Rehearsing", "rehearsing"},
      {"Running", "running"},
      {"Closed", "closed"}
    ]
  end

  def changeset(production, attrs) do
    production
    |> cast(attrs, [:title, :playwright, :venue, :start_date, :end_date, :status, :description])
    |> validate_required([:title, :venue, :start_date, :end_date, :status])
    |> validate_length(:title, min: 2, max: 120)
    |> validate_length(:venue, max: 120)
    |> validate_inclusion(:status, @statuses)
    |> validate_date_order()
  end

  defp validate_date_order(changeset) do
    start_date = get_field(changeset, :start_date)
    end_date = get_field(changeset, :end_date)

    if is_struct(start_date, Date) and is_struct(end_date, Date) and Date.compare(end_date, start_date) == :lt do
      add_error(changeset, :end_date, "must be on or after the opening date")
    else
      changeset
    end
  end
end
