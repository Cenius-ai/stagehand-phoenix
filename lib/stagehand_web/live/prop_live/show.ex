defmodule StagehandWeb.PropLive.Show do
  @moduledoc "One prop in full, with its check-out state and the actions on it."

  use StagehandWeb, :live_view

  alias Stagehand.{Productions, Props}
  alias Stagehand.Props.Prop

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
        {:ok, assign(socket, page_title: prop.name, production: production, prop: prop)}
    end
  end

  @impl true
  def handle_event("set_status", %{"status" => status}, socket) do
    case Props.set_status(socket.assigns.prop, status) do
      {:ok, prop} ->
        {:noreply,
         socket
         |> assign(prop: prop)
         |> put_flash(:info, "“#{prop.name}” is now #{String.replace(status, "_", " ")}.")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "That status change was rejected.")}
    end
  end

  def handle_event("delete", _params, socket) do
    {:ok, prop} = Props.delete_prop(socket.assigns.prop)

    {:noreply,
     socket
     |> put_flash(:info, "“#{prop.name}” removed from the inventory.")
     |> push_navigate(to: "/productions/#{socket.assigns.production.id}/props")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:props} />
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}/props"} label="Prop inventory" />

      <.page_header eyebrow={@production.title} title={@prop.name} size="lg">
        <:actions>
          <.pill tone={Format.prop_tone(@prop.status)} label={Prop.status_label(@prop.status)} />
          <button
            :if={@prop.status == "available"}
            type="button"
            class="btn btn--secondary"
            phx-click="set_status"
            phx-value-status="checked_out"
          >
            Mark checked out
          </button>
          <button
            :if={@prop.status == "checked_out"}
            type="button"
            class="btn btn--secondary"
            phx-click="set_status"
            phx-value-status="available"
          >
            Mark returned
          </button>
          <button
            :if={@prop.status in ["available", "checked_out"]}
            type="button"
            class="btn btn--ghost"
            phx-click="set_status"
            phx-value-status="damaged"
          >
            Flag damaged
          </button>
          <button
            :if={@prop.status != "lost"}
            type="button"
            class="btn btn--ghost"
            phx-click="set_status"
            phx-value-status="lost"
          >
            Flag lost
          </button>
          <a
            class="btn btn--secondary"
            href={~p"/productions/#{@production.id}/props/#{@prop.id}/edit"}
          >
            <.icon name="pencil" size="16" /> Edit
          </a>
          <button
            type="button"
            class="btn btn--danger"
            phx-click="delete"
            data-confirm={"Delete “#{@prop.name}” from the inventory?"}
          >
            <.icon name="trash" size="16" /> Delete
          </button>
        </:actions>
      </.page_header>

      <div class="split">
        <section class="panel">
          <div class="panel__head"><h2 class="panel__title">Prop record</h2></div>
          <div class="panel__body">
            <dl class="detail-list">
              <.detail label="Category">{@prop.category}</.detail>
              <.detail label="Status">{Prop.status_label(@prop.status)}</.detail>
              <.detail label="Location">{@prop.location || "Not assigned"}</.detail>
              <.detail label="Quantity">
                <span class="tabular">{@prop.quantity}</span>
                <span class="muted small"> held for this production</span>
              </.detail>
              <.detail label="Notes">{@prop.notes || "No notes recorded."}</.detail>
              <.detail label="Added">{Format.date(@prop.inserted_at && DateTime.to_date(@prop.inserted_at))}</.detail>
              <.detail label="Last updated">
                {Format.date(@prop.updated_at && DateTime.to_date(@prop.updated_at))}
              </.detail>
            </dl>
          </div>
        </section>

        <section class="panel">
          <div class="panel__head"><h2 class="panel__title">Handling</h2></div>
          <div class="panel__body stack">
            <p class="muted small">
              Check a prop out when it goes on stage or home with a performer, and return it to
              the store afterwards. Damaged or lost props stay visible on the status counts.
            </p>
            <a class="link-accent" href={~p"/productions/#{@production.id}/props"}>
              Back to the full inventory
            </a>
          </div>
        </section>
      </div>
    </Layouts.app>
    """
  end
end
