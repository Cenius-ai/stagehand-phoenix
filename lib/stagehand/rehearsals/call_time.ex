defmodule Stagehand.Rehearsals.CallTime do
  @moduledoc "When one person is called to one rehearsal (with an optional note)."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "call_times" do
    field :call_time, :time
    field :notes, :string

    belongs_to :rehearsal, Stagehand.Rehearsals.Rehearsal
    belongs_to :user, Stagehand.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(call_time, attrs) do
    call_time
    |> cast(attrs, [:call_time, :notes, :rehearsal_id, :user_id])
    |> validate_required([:call_time, :rehearsal_id, :user_id], message: "is required")
    |> validate_length(:notes, max: 300)
    |> unique_constraint([:rehearsal_id, :user_id],
      name: :call_times_rehearsal_id_user_id_index,
      match: :suffix,
      error_key: :user_id,
      message: "already has a call time for this rehearsal"
    )
  end
end
