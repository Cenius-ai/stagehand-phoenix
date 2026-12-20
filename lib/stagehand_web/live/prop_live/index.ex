defmodule StagehandWeb.PropLive.Index do
  @moduledoc """
  Prop inventory for one production: status counts, filter, search, quick
  check-out/return, edit and delete. Filters live in the URL so a reload keeps
  the operator's view.
  """

  use StagehandWeb, :live_view

  alias Stagehand.{Productions, Props}
  alias Stagehand.Props.Prop

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Productions.get_production(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "That production no longer exists.")
         |> push_navigate(to: "/productions")}

      production ->
        {:ok, assign(socket, page_title: "Props · #{production.title}", production: production)}
    end
  end

  @impl true
  def handle_params(params, _uri, socket) do
    status = params["status"] || "all"
    search = params["q"] || ""
    production = socket.assigns.production

    {:noreply,
     assign(socket,
       status: status,
       search: search,
       props: Props.list_props(production.id, status: status, search: search),
       counts: Props.status_counts(production.id),
       total_tracked: Props.total_quantity(production.id)
     )}
  end

  @impl true
  def handle_event("filter", %{"q" => search}, socket) do
    {:noreply, push_patch(socket, to: filters_path(socket.assigns, %{search: search}))}
  end

  def handle_event("set_status", %{"id" => id, "status" => status}, socket) do
    with %Prop{} = prop <- Props.get_prop(socket.assigns.production.id, id),
         {:ok, updated} <- Props.set_status(prop, status) do
      {:noreply,
       socket
       |> put_flash(:info, "“#{updated.name}” is now #{String.replace(status, "_", " ")}.")
       |> reload_props()}
    else
      _ ->
        {:noreply, put_flash(socket, :error, "That prop could not be updated.")}
    end
  end

  def handle_event("delete", %{"id" => id}, socket) do
    case Props.get_prop(socket.assigns.production.id, id) do
      %Prop{} = prop ->
        {:ok, deleted} = Props.delete_prop(prop)

        {:noreply,
         socket
         |> put_flash(:info, "“#{deleted.name}” removed from the inventory.")
         |> reload_props()}

      nil ->
        {:noreply, put_flash(socket, :error, "That prop is no longer in the inventory.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:props} />

        <div class="segmented" role="group" aria-label="Filter props by status">
          <.link
            patch={filters_path(assigns, %{status: "all"})}
            class={["segmented__item", @status == "all" && "is-active"]}
          >
            All <span class="tabular">{Enum.sum(Map.values(@counts))}</span>
          </.link>
          <.link
            :for={status <- Prop.statuses()}
            patch={filters_path(assigns, %{status: status})}
            class={["segmented__item", @status == status && "is-active"]}
          >
            {Prop.status_label(status)} <span class="tabular">{Map.get(@counts, status, 0)}</span>
          </.link>
        </div>

        <form phx-change="filter" class="filters" id="prop-filters">
          <div class="filter-search">
            <.icon name="search" size="16" />
            <input
              type="search"
              name="q"
              value={@search}
              class="input"
              placeholder="Search by name or location"
              aria-label="Search props"
              phx-debounce="250"
            />
          </div>
        </form>
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}"} label={@production.title} />

      <.page_header
        eyebrow="Prop inventory"
        title="Props"
        lede="Everything physical this production needs — status, where it lives and how many we hold."
      >
        <:actions>
          <a class="btn btn--primary" href={~p"/productions/#{@production.id}/props/new"}>
            <.icon name="plus" size="16" /> Add prop
          </a>
        </:actions>
      </.page_header>

      <div class="grid-metrics">
        <.metric label="Lines" value={length(@props)} hint="matching the filter" />
        <.metric label="Items held" value={@total_tracked} hint="total quantity" />
        <.metric label="Checked out" value={Map.get(@counts, "checked_out", 0)} hint="with the company" />
        <.metric
          label="Needs attention"
          value={Map.get(@counts, "damaged", 0) + Map.get(@counts, "lost", 0)}
          hint="damaged or lost"
        />
      </div>

      <div :if={@props == [] and (@search != "" or @status != "all")} class="empty section">
        <span class="empty__icon"><.icon name="search" size="22" /></span>
        <h2 class="empty__title">No props match that filter</h2>
        <p class="empty__message">
          Nothing matches {if @search != "", do: "“#{@search}”", else: "the selected status"} in {@production.title}.
        </p>
        <div class="empty__action">
          <.link patch={~p"/productions/#{@production.id}/props"} class="btn btn--secondary">
            Clear filters
          </.link>
        </div>
      </div>

      <div :if={@props == [] and @search == "" and @status == "all"} class="section">
        <.empty_state
          icon_name="box"
          title="No props in the inventory"
          message="Start with the hand props the actors carry, then add set dressing and practicals. Each prop records a status, a location and a quantity."
        >
          <:action>
            <a class="btn btn--primary" href={~p"/productions/#{@production.id}/props/new"}>
              Add the first prop
            </a>
          </:action>
        </.empty_state>
      </div>

      <div :if={@props != []} class="table-wrap section">
        <table class="table table--stack">
          <thead>
            <tr>
              <th scope="col">Prop</th>
              <th scope="col">Category</th>
              <th scope="col">Status</th>
              <th scope="col">Location</th>
              <th scope="col" class="num">Qty</th>
              <th scope="col"><span class="sr-only">Actions</span></th>
            </tr>
          </thead>
          <tbody>
            <tr :for={prop <- @props}>
              <td data-label="Prop">
                <a class="table__primary link-accent" href={~p"/productions/#{@production.id}/props/#{prop.id}"}>
                  {prop.name}
                </a>
                <div :if={prop.notes} class="muted small">{String.slice(prop.notes, 0, 60)}</div>
              </td>
              <td data-label="Category">{prop.category}</td>
              <td data-label="Status">
                <.pill tone={Format.prop_tone(prop.status)} label={Prop.status_label(prop.status)} />
              </td>
              <td data-label="Location">{prop.location || "—"}</td>
              <td data-label="Qty" class="num">{prop.quantity}</td>
              <td>
                <div class="row-actions">
                  <a
                    class="btn btn--ghost btn--sm"
                    href={~p"/productions/#{@production.id}/props/#{prop.id}/edit"}
                  >
                    Edit
                  </a>
                  <button
                    :if={prop.status == "available"}
                    type="button"
                    class="btn btn--ghost btn--sm"
                    phx-click="set_status"
                    phx-value-id={prop.id}
                    phx-value-status="checked_out"
                  >
                    Check out
                  </button>
                  <button
                    :if={prop.status == "checked_out"}
                    type="button"
                    class="btn btn--ghost btn--sm"
                    phx-click="set_status"
                    phx-value-id={prop.id}
                    phx-value-status="available"
                  >
                    Return
                  </button>
                  <button
                    type="button"
                    class="btn btn--ghost btn--sm"
                    phx-click="delete"
                    phx-value-id={prop.id}
                    data-confirm={"Delete “#{prop.name}” from the inventory?"}
                    aria-label={"Delete #{prop.name}"}
                  >
                    <.icon name="trash" size="14" />
                  </button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </Layouts.app>
    """
  end

  defp reload_props(socket) do
    production = socket.assigns.production

    assign(socket,
      props: Props.list_props(production.id, status: socket.assigns.status, search: socket.assigns.search),
      counts: Props.status_counts(production.id),
      total_tracked: Props.total_quantity(production.id)
    )
  end

  defp filters_path(assigns, overrides) do
    status = Map.get(overrides, :status, assigns.status)
    search = Map.get(overrides, :search, assigns.search)

    query =
      %{"status" => status, "q" => search}
      |> Enum.reject(fn {_key, value} -> value in [nil, "", "all"] end)
      |> URI.encode_query()

    base = "/productions/#{assigns.production.id}/props"
    if query == "", do: base, else: base <> "?" <> query
  end
end
