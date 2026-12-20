defmodule Stagehand.Productions do
  @moduledoc """
  Productions and their rosters. Productions are the workspace that owns props,
  cue sheets and rehearsals.
  """

  import Ecto.Query

  alias Stagehand.Productions.{Production, ProductionMember}
  alias Stagehand.Repo

  @doc "Productions, newest opening date first. Supports `:status` and `:search`."
  def list_productions(opts \\ []) do
    Production
    |> filter_status(Keyword.get(opts, :status, "all"))
    |> filter_search(Keyword.get(opts, :search, ""))
    |> order_by([p], desc: p.start_date, asc: p.title)
    |> Repo.all()
  end

  def get_production(id) when is_binary(id), do: Repo.get(Production, id)
  def get_production(_), do: nil

  def get_production!(id), do: Repo.get!(Production, id)

  @doc "Loads a production with everything the workspace screen needs."
  def get_production_with_details(id) do
    case get_production(id) do
      nil ->
        nil

      production ->
        Repo.preload(production,
          props: from(p in Stagehand.Props.Prop, order_by: [asc: p.name]),
          cue_sheets: from(c in Stagehand.CueSheets.CueSheet, order_by: [asc: c.position, asc: c.name]),
          rehearsals: from(r in Stagehand.Rehearsals.Rehearsal, order_by: [asc: r.date, asc: r.start_time]),
          production_members: from(m in ProductionMember, order_by: [asc: m.role_name])
        )
    end
  end

  def change_production(%Production{} = production, attrs \\ %{}) do
    Production.changeset(production, attrs)
  end

  def create_production(attrs) do
    %Production{}
    |> Production.changeset(attrs)
    |> Repo.insert()
  end

  def update_production(%Production{} = production, attrs) do
    production
    |> Production.changeset(attrs)
    |> Repo.update()
  end

  @doc "Deletes a production and everything scoped to it."
  def delete_production(%Production{} = production) do
    production_id = production.id

    Repo.transaction(fn ->
      scene_ids =
        Repo.all(
          from s in Stagehand.CueSheets.Scene,
            join: cs in Stagehand.CueSheets.CueSheet,
            on: s.cue_sheet_id == cs.id,
            where: cs.production_id == ^production_id,
            select: s.id
        )

      cue_ids =
        Repo.all(from c in Stagehand.CueSheets.Cue, where: c.scene_id in ^scene_ids, select: c.id)

      rehearsal_ids =
        Repo.all(
          from r in Stagehand.Rehearsals.Rehearsal,
            where: r.production_id == ^production_id,
            select: r.id
        )

      Repo.delete_all(from c in Stagehand.Rehearsals.CallTime, where: c.rehearsal_id in ^rehearsal_ids)
      Repo.delete_all(from r in Stagehand.Rehearsals.Rehearsal, where: r.id in ^rehearsal_ids)
      Repo.delete_all(from c in Stagehand.CueSheets.Cue, where: c.id in ^cue_ids)
      Repo.delete_all(from s in Stagehand.CueSheets.Scene, where: s.id in ^scene_ids)
      Repo.delete_all(from cs in Stagehand.CueSheets.CueSheet, where: cs.production_id == ^production_id)
      Repo.delete_all(from p in Stagehand.Props.Prop, where: p.production_id == ^production_id)
      Repo.delete_all(from m in ProductionMember, where: m.production_id == ^production_id)
      Repo.delete!(production)
    end)
  end

  @doc "Archives a production by flipping its status to `closed`."
  def archive_production(%Production{} = production) do
    update_production(production, %{status: "closed"})
  end

  ## Roster

  def list_members(production_id) do
    ProductionMember
    |> where([m], m.production_id == ^production_id)
    |> join(:inner, [m], u in assoc(m, :user))
    |> preload([m, u], user: u)
    |> order_by([m, u], asc: m.role_name, asc: u.name)
    |> Repo.all()
  end

  def get_member(production_id, user_id) do
    Repo.get_by(ProductionMember, production_id: production_id, user_id: user_id)
  end

  def change_member(%ProductionMember{} = member, attrs \\ %{}) do
    ProductionMember.changeset(member, attrs)
  end

  def add_member(production_id, user_id, role_name \\ "Actor", character_name \\ nil) do
    %ProductionMember{}
    |> ProductionMember.changeset(%{
      production_id: production_id,
      user_id: user_id,
      role_name: role_name,
      character_name: character_name
    })
    |> Repo.insert()
  end

  def remove_member(%ProductionMember{} = member), do: Repo.delete(member)

  def get_member!(id), do: Repo.get!(ProductionMember, id)

  @doc "Roster entries for one person, with their production loaded."
  def roster_for_user(user_id) do
    ProductionMember
    |> where([m], m.user_id == ^user_id)
    |> join(:inner, [m], p in assoc(m, :production))
    |> preload([m, p], production: p)
    |> order_by([m, p], asc: p.start_date)
    |> Repo.all()
  end

  @doc "The productions a given user is rostered on."
  def productions_for_user(user_id) do
    Production
    |> join(:inner, [p], m in ProductionMember, on: m.production_id == p.id)
    |> where([p, m], m.user_id == ^user_id)
    |> order_by([p], asc: p.title)
    |> Repo.all()
  end

  defp filter_status(query, status) when status in [nil, "", "all"], do: query

  defp filter_status(query, status) do
    if status in Production.statuses() do
      where(query, [p], p.status == ^status)
    else
      query
    end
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
          fragment("lower(?) LIKE ?", p.title, ^pattern) or
            fragment("lower(?) LIKE ?", p.playwright, ^pattern) or
            fragment("lower(?) LIKE ?", p.venue, ^pattern)
        )
    end
  end
end
