defmodule StagehandWeb.PropLive.New do
  @moduledoc "Add a prop to a production's inventory."

  use StagehandWeb, :live_view

  alias Stagehand.{Productions, Props}
  alias Stagehand.Props.Prop
  alias StagehandWeb.PropLive.FormComponent, as: PropForm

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
           page_title: "Add prop · #{production.title}",
           production: production,
           form: to_form(Props.change_prop(%Prop{}), as: :prop)
         )}
    end
  end

  @impl true
  def handle_event("validate", %{"prop" => params}, socket) do
    changeset =
      %Prop{}
      |> Props.change_prop(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset, as: :prop))}
  end

  def handle_event("save", %{"prop" => params}, socket) do
    case Props.create_prop(socket.assigns.production.id, params) do
      {:ok, prop} ->
        {:noreply,
         socket
         |> put_flash(:info, "“#{prop.name}” added to the prop inventory.")
         |> push_navigate(to: "/productions/#{socket.assigns.production.id}/props")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :prop))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:props} />
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}/props"} label="Prop inventory" />

      <.page_header
        eyebrow={@production.title}
        title="Add a prop"
        lede="Record what it is, where it lives and how many we hold. Multiples can share one line."
      />

      <div class="canvas__inner canvas__inner--form">
        <PropForm.prop_form
          form={@form}
          cancel_to={~p"/productions/#{@production.id}/props"}
          submit_label="Add prop"
        />
      </div>
    </Layouts.app>
    """
  end
end
