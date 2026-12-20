defmodule StagehandWeb.ProductionLive.New do
  @moduledoc "Create a production (stage management only)."

  use StagehandWeb, :live_view

  alias Stagehand.Productions
  alias Stagehand.Productions.Production
  alias StagehandWeb.ProductionLive.FormComponent, as: ProductionForm

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       page_title: "New production",
       form: to_form(Productions.change_production(%Production{}), as: :production)
     )}
  end

  @impl true
  def handle_event("validate", %{"production" => params}, socket) do
    changeset =
      %Production{}
      |> Productions.change_production(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset, as: :production))}
  end

  def handle_event("save", %{"production" => params}, socket) do
    case Productions.create_production(params) do
      {:ok, production} ->
        {:noreply,
         socket
         |> put_flash(:info, "“#{production.title}” created. Add props, cues and calls next.")
         |> push_navigate(to: "/productions/#{production.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :production))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <.back_link to={~p"/productions"} label="All productions" />

      <.page_header
        eyebrow="New production"
        title="Set up a show"
        lede="Dates and venue are required — they drive the schedule shown to the company."
      />

      <div class="canvas__inner canvas__inner--form">
        <ProductionForm.production_form
          form={@form}
          cancel_to={~p"/productions"}
          submit_label="Create production"
        />
      </div>
    </Layouts.app>
    """
  end
end
