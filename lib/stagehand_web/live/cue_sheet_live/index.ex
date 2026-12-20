defmodule StagehandWeb.CueSheetLive.Index do
  @moduledoc "Cue sheets for one production, with a route into the editor and the run mode."

  use StagehandWeb, :live_view

  alias Stagehand.{CueSheets, Productions}

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Productions.get_production(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "That production no longer exists.")
         |> push_navigate(to: "/productions")}

      production ->
        {:ok,
         assign(socket,
           page_title: "Cue sheets · #{production.title}",
           production: production,
           cue_sheets: CueSheets.list_cue_sheets(production.id)
         )}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    case CueSheets.get_cue_sheet(id) do
      %{production_id: production_id} = cue_sheet
      when production_id == socket.assigns.production.id ->
        {:ok, deleted} = CueSheets.delete_cue_sheet(cue_sheet)
        production_id = socket.assigns.production.id

        {:noreply,
         socket
         |> put_flash(:info, "“#{deleted.name}” deleted with its scenes and cues.")
         |> assign(cue_sheets: CueSheets.list_cue_sheets(production_id))}

      _ ->
        {:noreply, put_flash(socket, :error, "That cue sheet is not part of this production.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:cue_sheets} />
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}"} label={@production.title} />

      <.page_header
        eyebrow="Cue sheets"
        title="Lighting and sound paperwork"
        lede="One sheet per act or department run. Build the scenes and cues here, then take the sheet into run mode on the desk."
      >
        <:actions>
          <a class="btn btn--primary" href={~p"/productions/#{@production.id}/cue-sheets/new"}>
            <.icon name="plus" size="16" /> New cue sheet
          </a>
        </:actions>
      </.page_header>

      <div :if={@cue_sheets == []}>
        <.empty_state
          icon_name="sheet"
          title="No cue sheets yet"
          message="Create a cue sheet for the act or department, then add its scenes and lighting or sound cues."
        >
          <:action>
            <a class="btn btn--primary" href={~p"/productions/#{@production.id}/cue-sheets/new"}>
              Create the first cue sheet
            </a>
          </:action>
        </.empty_state>
      </div>

      <div :if={@cue_sheets != []} class="grid-cards">
        <article :for={sheet <- @cue_sheets} class="card lift">
          <div class="cluster between">
            <h2 class="card__title">
              <a class="link-accent" href={~p"/cue-sheets/#{sheet.id}"}>{sheet.name}</a>
            </h2>
            <.pill tone="muted" label={"v#{sheet.position}"} />
          </div>
          <p class="muted small">{sheet.description || "No description yet."}</p>
          <div class="card__meta">
            <span>{Format.count_label(sheet.scene_count, "scene")}</span>
            <span>{Format.count_label(sheet.cue_count, "cue")}</span>
          </div>
          <div class="cluster">
            <a class="btn btn--secondary btn--sm" href={~p"/cue-sheets/#{sheet.id}"}>Open editor</a>
            <a class="btn btn--primary btn--sm" href={~p"/cue-sheets/#{sheet.id}/run"}>
              <.icon name="play" size="14" /> Run
            </a>
            <button
              type="button"
              class="btn btn--ghost btn--sm"
              phx-click="delete"
              phx-value-id={sheet.id}
              data-confirm={"Delete “#{sheet.name}” and all of its scenes and cues?"}
            >
              <.icon name="trash" size="14" />
            </button>
          </div>
        </article>
      </div>
    </Layouts.app>
    """
  end
end
