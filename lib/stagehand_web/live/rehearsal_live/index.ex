defmodule StagehandWeb.RehearsalLive.Index do
  @moduledoc "Rehearsals for a production, each linking to its call sheet."

  use StagehandWeb, :live_view

  alias Stagehand.{Productions, Rehearsals}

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
           page_title: "Rehearsals · #{production.title}",
           production: production,
           rehearsals: Rehearsals.list_rehearsals(production.id)
         )}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    case Rehearsals.get_rehearsal(id) do
      %{production_id: production_id} = rehearsal
      when production_id == socket.assigns.production.id ->
        {:ok, deleted} = Rehearsals.delete_rehearsal(rehearsal)
        production_id = socket.assigns.production.id

        {:noreply,
         socket
         |> put_flash(:info, "The rehearsal on #{Format.date(deleted.date)} was deleted.")
         |> assign(rehearsals: Rehearsals.list_rehearsals(production_id))}

      _ ->
        {:noreply, put_flash(socket, :error, "That rehearsal is not part of this production.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:rehearsals} />
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}"} label={@production.title} />

      <.page_header
        eyebrow="Rehearsal schedule"
        title="Rehearsals"
        lede="Every block in the rehearsal room. Open one to give each cast member their own call time."
      >
        <:actions>
          <a class="btn btn--primary" href={~p"/productions/#{@production.id}/rehearsals/new"}>
            <.icon name="plus" size="16" /> Schedule rehearsal
          </a>
        </:actions>
      </.page_header>

      <div :if={@rehearsals == []}>
        <.empty_state
          icon_name="calendar"
          title="No rehearsals scheduled"
          message="Schedule the first rehearsal with a date, a start and end time and a location. You can add individual call times straight afterwards."
        >
          <:action>
            <a class="btn btn--primary" href={~p"/productions/#{@production.id}/rehearsals/new"}>
              Schedule the first rehearsal
            </a>
          </:action>
        </.empty_state>
      </div>

      <div :if={@rehearsals != []} class="table-wrap">
        <table class="table table--stack">
          <thead>
            <tr>
              <th scope="col">Date</th>
              <th scope="col">Block</th>
              <th scope="col">Location</th>
              <th scope="col" class="num">Calls</th>
              <th scope="col">Notes</th>
              <th scope="col"><span class="sr-only">Actions</span></th>
            </tr>
          </thead>
          <tbody>
            <tr :for={rehearsal <- @rehearsals}>
              <td data-label="Date" class="table__primary">{Format.day_label(rehearsal.date)}</td>
              <td data-label="Block" class="tabular">
                {Format.time_range(rehearsal.start_time, rehearsal.end_time)}
              </td>
              <td data-label="Location">{rehearsal.location}</td>
              <td data-label="Calls" class="num">{rehearsal.call_count}</td>
              <td data-label="Notes" class="muted">{String.slice(rehearsal.notes || "—", 0, 70)}</td>
              <td>
                <div class="row-actions">
                  <a class="btn btn--ghost btn--sm" href={~p"/rehearsals/#{rehearsal.id}/call-times"}>
                    Call sheet
                  </a>
                  <button
                    type="button"
                    class="btn btn--ghost btn--sm"
                    phx-click="delete"
                    phx-value-id={rehearsal.id}
                    data-confirm={"Delete the rehearsal on #{Format.date(rehearsal.date)} and its call times?"}
                    aria-label={"Delete rehearsal on #{Format.date(rehearsal.date)}"}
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
end
