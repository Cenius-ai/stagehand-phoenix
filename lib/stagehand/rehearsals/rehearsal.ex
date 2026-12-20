defmodule Stagehand.Rehearsals.Rehearsal do
  @moduledoc "A rehearsal block for a production, with per-member call times."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "rehearsals" do
    field :date, :date
    field :start_time, :time
    field :end_time, :time
    field :location, :string
    field :notes, :string
    # filled by Stagehand.Rehearsals.list_rehearsals/1 for list screens
    field :call_count, :integer, virtual: true, default: 0

    belongs_to :production, Stagehand.Productions.Production
    has_many :call_times, Stagehand.Rehearsals.CallTime

    timestamps(type: :utc_datetime)
  end

  def changeset(rehearsal, attrs) do
    rehearsal
    |> cast(attrs, [:date, :start_time, :end_time, :location, :notes, :production_id])
    |> validate_required([:date, :start_time, :end_time, :location, :production_id])
    |> validate_length(:location, min: 2, max: 120)
    |> validate_length(:notes, max: 1_000)
    |> validate_time_order()
  end

  defp validate_time_order(changeset) do
    start_time = get_field(changeset, :start_time)
    end_time = get_field(changeset, :end_time)

    if is_struct(start_time, Time) and is_struct(end_time, Time) and Time.compare(end_time, start_time) != :gt do
      add_error(changeset, :end_time, "must be after the start time")
    else
      changeset
    end
  end
end
