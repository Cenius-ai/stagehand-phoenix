defmodule StagehandWeb.PropLive.Edit do
  @moduledoc "Edit one prop."

  use StagehandWeb, :live_view

  alias Stagehand.{Productions, Props}
  alias StagehandWeb.PropLive.FormComponent, as: PropForm

  @impl true
  def mount(%{"id" => id, "prop_id" => prop_id}, _session, socket) do
    production = Productions.get_production(id)
    prop = production && Props.get_prop(production.id, prop_id)

    cond do
      is_nil(production) ->
        {:ok,
         socket
         |> put_flash(:error, "That production no longer exists.")
         |> push_navigate(to: "/productions")}

      is_nil(prop) ->
        {:ok,
         socket
         |> put_flash(:error, "That prop is not in this production's inventory.")
         |> push_navigate(to: "/productions/#{production.id}/props")}

      true ->
        {:ok,
         assign(socket,
           page_title: "Edit #{prop.name}",
           production: production,
           prop: prop,
           form: to_form(Props.change_prop(prop), as: :prop)
         )}
    end
  end

  @impl true
  def handle_event("validate", %{"prop" => params}, socket) do
    changeset =
      socket.assigns.prop
      |> Props.change_prop(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset, as: :prop))}
  end

  def handle_event("save", %{"prop" => params}, socket) do
    case Props.update_prop(socket.assigns.prop, params) do
      {:ok, prop} ->
        {:noreply,
         socket
         |> put_flash(:info, "“#{prop.name}” updated.")
         |> push_navigate(to: "/productions/#{socket.assigns.production.id}/props/#{prop.id}")}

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

      <.back_link
        to={~p"/productions/#{@production.id}/props/#{@prop.id}"}
        label={@prop.name}
      />

      <.page_header eyebrow={@production.title} title={"Edit #{@prop.name}"} />

      <div class="canvas__inner canvas__inner--form">
        <PropForm.prop_form
          form={@form}
          cancel_to={~p"/productions/#{@production.id}/props/#{@prop.id}"}
          submit_label="Save prop"
        />
      </div>
    </Layouts.app>
    """
  end
end
