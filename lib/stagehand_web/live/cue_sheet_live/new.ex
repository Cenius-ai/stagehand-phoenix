defmodule StagehandWeb.CueSheetLive.New do
  @moduledoc "Create a cue sheet for a production."

  use StagehandWeb, :live_view

  alias Stagehand.{CueSheets, Productions}
  alias Stagehand.CueSheets.CueSheet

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
           page_title: "New cue sheet · #{production.title}",
           production: production,
           form: to_form(CueSheets.change_cue_sheet(%CueSheet{}), as: :cue_sheet)
         )}
    end
  end

  @impl true
  def handle_event("validate", %{"cue_sheet" => params}, socket) do
    changeset =
      %CueSheet{}
      |> CueSheets.change_cue_sheet(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset, as: :cue_sheet))}
  end

  def handle_event("save", %{"cue_sheet" => params}, socket) do
    case CueSheets.create_cue_sheet(socket.assigns.production.id, params) do
      {:ok, cue_sheet} ->
        {:noreply,
         socket
         |> put_flash(:info, "“#{cue_sheet.name}” created. Add the first scene below.")
         |> push_navigate(to: "/cue-sheets/#{cue_sheet.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :cue_sheet))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:cue_sheets} />
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}/cue-sheets"} label="Cue sheets" />

      <.page_header
        eyebrow={@production.title}
        title="New cue sheet"
        lede="Name it for the act or department run — “Act One”, “Sound plot”, “Pre-show”. Scenes and cues come next."
      />

      <div class="canvas__inner canvas__inner--form">
        <.form for={@form} id="cue-sheet-form" phx-change="validate" phx-submit="save" class="stack">
          <.form_errors form={@form} />

          <.input
            field={@form[:name]}
            type="text"
            label="Cue sheet name"
            placeholder="Act Two"
            maxlength="120"
            autocomplete="off"
          />
          <.input
            field={@form[:description]}
            type="textarea"
            label="Description"
            rows="3"
            maxlength="1000"
            placeholder="What this sheet covers and who runs it."
          />

          <div class="form-actions">
            <.button type="submit" variant="primary" phx-disable-with="Creating…">
              Create cue sheet
            </.button>
            <a class="btn btn--secondary" href={~p"/productions/#{@production.id}/cue-sheets"}>
              Cancel
            </a>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end
end
