defmodule Stagehand.Rehearsals do
  @moduledoc """
  Rehearsals and the per-member call times attached to them. Cast members read
  their own upcoming calls from here — every query is scoped by user id.
  """

  import Ecto.Query

  alias Stagehand.Rehearsals.{CallTime, Rehearsal}
  alias Stagehand.Repo

  ## Rehearsals

  def list_rehearsals(production_id) do
    Rehearsal
    |> where([r], r.production_id == ^production_id)
    |> order_by([r], asc: r.date, asc: r.start_time)
    |> Repo.all()
    |> with_call_counts()
  end

  @doc "Rehearsals for a production that have not happened yet, soonest first."
  def upcoming_rehearsals(production_id, limit \\ 5) do
    today = Date.utc_today()

    Rehearsal
    |> where([r], r.production_id == ^production_id and r.date >= ^today)
    |> order_by([r], asc: r.date, asc: r.start_time)
    |> limit(^limit)
    |> Repo.all()
    |> with_call_counts()
  end

  @doc "Every upcoming rehearsal across all productions (admin dashboard)."
  def list_upcoming_rehearsals(limit) do
    today = Date.utc_today()

    Rehearsal
    |> where([r], r.date >= ^today)
    |> join(:inner, [r], p in assoc(r, :production))
    |> preload([r, p], production: p)
    |> order_by([r], asc: r.date, asc: r.start_time)
    |> limit(^limit)
    |> Repo.all()
  end

  def get_rehearsal(id) when is_binary(id), do: Repo.get(Rehearsal, id)
  def get_rehearsal(_), do: nil

  def get_rehearsal_with_production(id) do
    case get_rehearsal(id) do
      nil -> nil
      rehearsal -> Repo.preload(rehearsal, :production)
    end
  end

  def change_rehearsal(%Rehearsal{} = rehearsal, attrs \\ %{}) do
    Rehearsal.changeset(rehearsal, attrs)
  end

  def create_rehearsal(production_id, attrs) do
    %Rehearsal{production_id: production_id}
    |> Rehearsal.changeset(attrs)
    |> Repo.insert()
  end

  def update_rehearsal(%Rehearsal{} = rehearsal, attrs) do
    rehearsal
    |> Rehearsal.changeset(attrs)
    |> Repo.update()
  end

  def delete_rehearsal(%Rehearsal{} = rehearsal) do
    Repo.transaction(fn ->
      call_ids = Repo.all(from c in CallTime, where: c.rehearsal_id == ^rehearsal.id, select: c.id)
      Repo.delete_all(from c in CallTime, where: c.id in ^call_ids)
      Repo.delete!(rehearsal)
    end)
  end

  defp with_call_counts(rehearsals) do
    ids = Enum.map(rehearsals, & &1.id)

    counts =
      CallTime
      |> where([c], c.rehearsal_id in ^ids)
      |> group_by([c], c.rehearsal_id)
      |> select([c], {c.rehearsal_id, count(c.id)})
      |> Repo.all()
      |> Map.new()

    Enum.map(rehearsals, &Map.put(&1, :call_count, Map.get(counts, &1.id, 0)))
  end

  @doc "Total number of rehearsals on the books."
  def total_rehearsals do
    Rehearsal |> select([r], count(r.id)) |> Repo.one()
  end

  ## Call times

  @doc "Call sheet for one rehearsal: every call time with its person loaded."
  def list_call_times(rehearsal_id) do
    CallTime
    |> where([c], c.rehearsal_id == ^rehearsal_id)
    |> join(:inner, [c], u in assoc(c, :user))
    |> preload([c, u], user: u)
    |> order_by([c, u], asc: c.call_time, asc: u.name)
    |> Repo.all()
  end

  def get_call_time(id) when is_binary(id), do: Repo.get(CallTime, id)
  def get_call_time(_), do: nil

  def change_call_time(%CallTime{} = call_time, attrs \\ %{}) do
    CallTime.changeset(call_time, attrs)
  end

  def create_call_time(rehearsal_id, user_id, call_time, notes \\ nil) do
    %CallTime{}
    |> CallTime.changeset(%{
      rehearsal_id: rehearsal_id,
      user_id: user_id,
      call_time: call_time,
      notes: notes
    })
    |> Repo.insert()
  end

  def update_call_time(%CallTime{} = call_time, attrs) do
    call_time
    |> CallTime.changeset(attrs)
    |> Repo.update()
  end

  def delete_call_time(%CallTime{} = call_time), do: Repo.delete(call_time)

  @doc """
  Upcoming call times for one person only. The user id always comes from the
  signed-in session, never from the request.
  """
  def list_calls_for_user(user_id) do
    today = Date.utc_today()

    CallTime
    |> where([c], c.user_id == ^user_id)
    |> join(:inner, [c], r in assoc(c, :rehearsal), on: r.date >= ^today)
    |> join(:inner, [c, r], p in assoc(r, :production))
    |> preload([c, r, p], rehearsal: {r, production: p})
    |> order_by([c, r], asc: r.date, asc: c.call_time)
    |> Repo.all()
  end

  @doc "The signed-in person's next call, if any."
  def next_call_for_user(user_id) do
    user_id
    |> list_calls_for_user()
    |> List.first()
  end

  @doc "How many call times are already attached to a rehearsal."
  def call_times_count(rehearsal_id) do
    CallTime
    |> where([c], c.rehearsal_id == ^rehearsal_id)
    |> select([c], count(c.id))
    |> Repo.one()
  end
end
