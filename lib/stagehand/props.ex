defmodule Stagehand.Props do
  @moduledoc "Prop inventory for a production: list, filter, create, edit, check out and return."

  import Ecto.Query

  alias Stagehand.Props.Prop
  alias Stagehand.Repo

  @statuses ~w(available checked_out lost damaged)

  @doc """
  Props belonging to a production, ordered by category then name.

  Options: `:status` (`"all"` or one of the prop statuses), `:search` (matches the
  prop name, case-insensitively) and `:category`.
  """
  def list_props(production_id, opts \\ []) do
    Prop
    |> where([p], p.production_id == ^production_id)
    |> filter_status(Keyword.get(opts, :status, "all"))
    |> filter_category(Keyword.get(opts, :category, "all"))
    |> filter_search(Keyword.get(opts, :search, ""))
    |> order_by([p], asc: p.category, asc: p.name)
    |> Repo.all()
  end

  def get_prop(production_id, id) when is_binary(id) do
    Repo.get_by(Prop, id: id, production_id: production_id)
  end

  def get_prop(_production_id, _id), do: nil

  def change_prop(%Prop{} = prop, attrs \\ %{}) do
    Prop.changeset(prop, attrs)
  end

  def create_prop(production_id, attrs) do
    %Prop{production_id: production_id}
    |> Prop.changeset(attrs)
    |> Repo.insert()
  end

  def update_prop(%Prop{} = prop, attrs) do
    prop
    |> Prop.changeset(attrs)
    |> Repo.update()
  end

  def delete_prop(%Prop{} = prop), do: Repo.delete(prop)

  @doc "Marks a prop checked out or available again."
  def set_status(%Prop{} = prop, status) when status in @statuses do
    update_prop(prop, %{status: status})
  end

  @doc "Counts per status for a production, always including the zero counts."
  def status_counts(production_id) do
    counts =
      Prop
      |> where([p], p.production_id == ^production_id)
      |> group_by([p], p.status)
      |> select([p], {p.status, count(p.id)})
      |> Repo.all()
      |> Map.new()

    Map.new(Prop.statuses(), fn status -> {status, Map.get(counts, status, 0)} end)
  end

  @doc "Total number of individual prop items held for a production."
  def total_quantity(production_id) do
    Prop
    |> where([p], p.production_id == ^production_id)
    |> select([p], coalesce(sum(p.quantity), 0))
    |> Repo.one()
  end

  @doc "Total prop items held across every production."
  def total_all_quantity do
    Prop
    |> select([p], coalesce(sum(p.quantity), 0))
    |> Repo.one()
  end

  @doc "Prop counts by status across every production."
  def global_status_counts do
    counts =
      Prop
      |> group_by([p], p.status)
      |> select([p], {p.status, count(p.id)})
      |> Repo.all()
      |> Map.new()

    Map.new(Prop.statuses(), fn status -> {status, Map.get(counts, status, 0)} end)
  end

  defp filter_status(query, status) when status in [nil, "", "all"], do: query

  defp filter_status(query, status) do
    if status in Prop.statuses() do
      where(query, [p], p.status == ^status)
    else
      query
    end
  end

  defp filter_category(query, category) when category in [nil, "", "all"], do: query

  defp filter_category(query, category) do
    where(query, [p], p.category == ^category)
  end

  defp filter_search(query, search) do
    case search |> to_string() |> String.trim() do
      "" ->
        query

      term ->
        pattern = "%" <> String.downcase(term) <> "%"

        where(
          query,
          [p],
          fragment("lower(?) LIKE ?", p.name, ^pattern) or
            fragment("lower(?) LIKE ?", p.location, ^pattern)
        )
    end
  end
end
