defmodule StagehandWeb.RehearsalLive.New do
  @moduledoc "Schedule a rehearsal for a production."

  use StagehandWeb, :live_view

  alias Stagehand.{Productions, Rehearsals}
  alias Stagehand.Rehearsals.Rehearsal

  @default_start ~T[18:30:00]
  @default_end ~T[21:30:00]

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Productions.get_production(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "That production no longer exists.")
         |> push_navigate(to: "/productions")}

      production ->
        defaults = %{
          "date" => Date.to_iso8601(Date.utc_today()),
          "start_time" => Time.to_iso8601(@default_start),
          "end_time" => Time.to_iso8601(@default_end),
          "location" => default_location(production)
        }

        {:ok,
         assign(socket,
           page_title: "New rehearsal · #{production.title}",
           production: production,
           form: to_form(Rehearsals.change_rehearsal(%Rehearsal{}, defaults), as: :rehearsal)
         )}
    end
  end

  @impl true
  def handle_event("validate", %{"rehearsal" => params}, socket) do
    changeset =
      %Rehearsal{production_id: socket.assigns.production.id}
      |> Rehearsals.change_rehearsal(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset, as: :rehearsal))}
  end

  def handle_event("save", %{"rehearsal" => params}, socket) do
    case Rehearsals.create_rehearsal(socket.assigns.production.id, params) do
      {:ok, rehearsal} ->
        {:noreply,
         socket
         |> put_flash(:info, "Rehearsal scheduled. Add each cast member's call time.")
         |> push_navigate(to: "/rehearsals/#{rehearsal.id}/call-times")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :rehearsal))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:rehearsals} />
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}/rehearsals"} label="Rehearsals" />

      <.page_header
        eyebrow={@production.title}
        title="Schedule a rehearsal"
        lede="The block the company is called for. Individual call times are set per person on the call sheet."
      />

      <div class="canvas__inner canvas__inner--form">
        <.form for={@form} id="rehearsal-form" phx-change="validate" phx-submit="save" class="stack">
          <.form_errors form={@form} />

          <div class="form-grid form-grid--two">
            <.input field={@form[:date]} type="date" label="Date" />
            <.input field={@form[:start_time]} type="time" label="Start time" />
            <.input
              field={@form[:end_time]}
              type="time"
              label="End time"
              hint="Must be after the start time."
            />
            <.input
              field={@form[:location]}
              type="text"
              label="Location"
              placeholder="Rehearsal Room 2"
              maxlength="120"
              autocomplete="off"
            />
            <.input
              field={@form[:notes]}
              type="textarea"
              label="Notes"
              class="field--wide"
              rows="3"
              maxlength="1000"
              placeholder="What is being worked, who is needed, anything the company should bring."
            />
          </div>

          <div class="form-actions">
            <.button type="submit" variant="primary" phx-disable-with="Scheduling…">
              Schedule rehearsal
            </.button>
            <a class="btn btn--secondary" href={~p"/productions/#{@production.id}/rehearsals"}>
              Cancel
            </a>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end

  defp default_location(production) do
    if production.venue, do: "#{production.venue} — rehearsal room", else: "Rehearsal room"
  end
end
