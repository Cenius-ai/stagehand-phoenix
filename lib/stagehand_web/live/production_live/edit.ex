defmodule StagehandWeb.ProductionLive.Edit do
  @moduledoc "Edit or archive a production (stage management only)."

  use StagehandWeb, :live_view

  alias Stagehand.Productions
  alias StagehandWeb.ProductionLive.FormComponent, as: ProductionForm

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
           page_title: "Edit #{production.title}",
           production: production,
           form: to_form(Productions.change_production(production), as: :production)
         )}
    end
  end

  @impl true
  def handle_event("validate", %{"production" => params}, socket) do
    changeset =
      socket.assigns.production
      |> Productions.change_production(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset, as: :production))}
  end

  def handle_event("save", %{"production" => params}, socket) do
    case Productions.update_production(socket.assigns.production, params) do
      {:ok, production} ->
        {:noreply,
         socket
         |> put_flash(:info, "“#{production.title}” updated.")
         |> push_navigate(to: "/productions/#{production.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :production))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <.back_link to={~p"/productions/#{@production.id}"} label={@production.title} />

      <.page_header eyebrow="Edit production" title={@production.title}>
        <:actions>
          <a class="btn btn--secondary" href={~p"/productions/#{@production.id}/cast"}>
            Cast roster
          </a>
        </:actions>
      </.page_header>

      <div class="canvas__inner canvas__inner--form">
        <ProductionForm.production_form
          form={@form}
          cancel_to={~p"/productions/#{@production.id}"}
          submit_label="Save changes"
        />
      </div>
    </Layouts.app>
    """
  end
end
