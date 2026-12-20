defmodule StagehandWeb.ProductionLive.Index do
  @moduledoc "All productions, with a status filter and search kept in the URL."

  use StagehandWeb, :live_view

  alias Stagehand.Productions

  @filters [
    {"All", "all"},
    {"Planning", "planning"},
    {"Rehearsing", "rehearsing"},
    {"Running", "running"},
    {"Closed", "closed"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Productions", filters: @filters)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    status = params["status"] || "all"
    search = params["q"] || ""

    {:noreply,
     assign(socket,
       status: status,
       search: search,
       productions: Productions.list_productions(status: status, search: search),
       counts: status_counts()
     )}
  end

  @impl true
  def handle_event("filter", %{"q" => search}, socket) do
    {:noreply, push_patch(socket, to: filters_path(socket, %{search: search}))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <div class="segmented" role="group" aria-label="Filter productions by status">
          <.link
            :for={{label, value} <- @filters}
            patch={filters_path(assigns, %{status: value})}
            class={["segmented__item", @status == value && "is-active"]}
            aria-current={@status == value && "true"}
          >
            {label}
            <span class="tabular">{Map.get(@counts, value, 0)}</span>
          </.link>
        </div>

        <form phx-change="filter" class="filters" id="production-filters">
          <div class="filter-search">
            <.icon name="search" size="16" />
            <input
              type="search"
              name="q"
              value={@search}
              class="input"
              placeholder="Search title, playwright or venue"
              aria-label="Search productions"
              phx-debounce="250"
            />
          </div>
        </form>
      </:subnav>

      <.page_header
        eyebrow="Workspace"
        title="Productions"
        lede="Every show on the books. Open one to manage its props, cue sheets, rehearsals and cast."
      >
        <:actions>
          <a class="btn btn--primary" href={~p"/productions/new"}>
            <.icon name="plus" size="16" /> New production
          </a>
        </:actions>
      </.page_header>

      <div :if={@productions == [] and (@search != "" or @status != "all")} class="empty">
        <span class="empty__icon"><.icon name="search" size="22" /></span>
        <h2 class="empty__title">No productions match that filter</h2>
        <p class="empty__message">
          Nothing matches {if @search != "", do: "“#{@search}”", else: "the selected status"}. Try a different search or clear the filters.
        </p>
        <div class="empty__action">
          <.link patch={~p"/productions"} class="btn btn--secondary">Clear filters</.link>
        </div>
      </div>

      <div :if={@productions == [] and @search == "" and @status == "all"}>
        <.empty_state
          icon_name="sheet"
          title="No productions yet"
          message="A production is the workspace that holds the prop inventory, cue sheets, rehearsal calls and cast roster. Create the first show to get started."
        >
          <:action>
            <a class="btn btn--primary" href={~p"/productions/new"}>Create the first production</a>
          </:action>
        </.empty_state>
      </div>

      <div :if={@productions != []} class="table-wrap">
        <table class="table table--stack">
          <thead>
            <tr>
              <th scope="col">Production</th>
              <th scope="col">Venue</th>
              <th scope="col">Dates</th>
              <th scope="col">Status</th>
              <th scope="col"><span class="sr-only">Actions</span></th>
            </tr>
          </thead>
          <tbody>
            <tr :for={production <- @productions}>
              <td data-label="Production">
                <a class="table__primary link-accent" href={~p"/productions/#{production.id}"}>
                  {production.title}
                </a>
                <div class="muted small">{production.playwright}</div>
              </td>
              <td data-label="Venue">{production.venue}</td>
              <td data-label="Dates">
                {Format.date_range(production.start_date, production.end_date)}
              </td>
              <td data-label="Status">
                <.pill tone={Format.production_tone(production.status)} label={production.status} />
              </td>
              <td>
                <div class="row-actions">
                  <a class="btn btn--ghost btn--sm" href={~p"/productions/#{production.id}"}>
                    Open
                  </a>
                  <a class="btn btn--ghost btn--sm" href={~p"/productions/#{production.id}/edit"}>
                    Edit
                  </a>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </Layouts.app>
    """
  end

  defp status_counts do
    counts = Productions.list_productions() |> Enum.frequencies_by(& &1.status)
    Map.put(counts, "all", Enum.sum(Map.values(counts)))
  end

  defp filters_path(assigns, overrides) do
    status = Map.get(overrides, :status, assigns.status)
    search = Map.get(overrides, :search, assigns.search)

    query =
      %{"status" => status, "q" => search}
      |> Enum.reject(fn {_key, value} -> value in [nil, "", "all"] end)
      |> URI.encode_query()

    if query == "", do: "/productions", else: "/productions?" <> query
  end
end
