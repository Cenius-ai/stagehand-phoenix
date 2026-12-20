defmodule StagehandWeb.RehearsalLive.Show do
  @moduledoc """
  The call sheet for one rehearsal: one row per person with their own call time,
  plus the rehearsal details and an inline edit for the block itself.
  """

  use StagehandWeb, :live_view

  alias Stagehand.{Productions, Rehearsals}
  alias Stagehand.Rehearsals.CallTime

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Rehearsals.get_rehearsal_with_production(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "That rehearsal no longer exists.")
         |> push_navigate(to: "/productions")}

      rehearsal ->
        {:ok,
         socket
         |> assign(page_title: "Call sheet · #{Format.date(rehearsal.date)}", rehearsal: rehearsal)
         |> assign_roster_and_forms()
         |> assign(editing: false)}
    end
  end

  @impl true
  def handle_event("validate", %{"rehearsal" => params}, socket) do
    changeset =
      socket.assigns.rehearsal
      |> Rehearsals.change_rehearsal(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, editing: true, rehearsal_form: to_form(changeset, as: :rehearsal))}
  end

  def handle_event("start_edit", _params, socket) do
    {:noreply,
     assign(socket,
       editing: true,
       rehearsal_form:
         to_form(Rehearsals.change_rehearsal(socket.assigns.rehearsal), as: :rehearsal)
     )}
  end

  def handle_event("cancel_edit", _params, socket) do
    {:noreply, assign(socket, editing: false)}
  end

  def handle_event("save_rehearsal", %{"rehearsal" => params}, socket) do
    case Rehearsals.update_rehearsal(socket.assigns.rehearsal, params) do
      {:ok, rehearsal} ->
        socket =
          socket
          |> assign(rehearsal: rehearsal, editing: false)
          |> put_flash(:info, "Rehearsal updated.")

        {:noreply, assign_roster_and_forms(socket)}

      {:error, changeset} ->
        {:noreply,
         assign(socket, editing: true, rehearsal_form: to_form(changeset, as: :rehearsal))}
    end
  end

  def handle_event("delete_rehearsal", _params, socket) do
    {:ok, rehearsal} = Rehearsals.delete_rehearsal(socket.assigns.rehearsal)

    {:noreply,
     socket
     |> put_flash(:info, "The rehearsal on #{Format.date(rehearsal.date)} was deleted.")
     |> push_navigate(to: "/productions/#{rehearsal.production_id}/rehearsals")}
  end

  def handle_event("validate_call_time", %{"call_time" => params}, socket) do
    changeset =
      %CallTime{rehearsal_id: socket.assigns.rehearsal.id}
      |> Rehearsals.change_call_time(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, call_time_form: to_form(changeset, as: :call_time))}
  end

  def handle_event("add_call_time", %{"call_time" => params}, socket) do
    case Rehearsals.create_call_time(
           socket.assigns.rehearsal.id,
           params["user_id"],
           params["call_time"],
           presence(params["notes"])
         ) do
      {:ok, call_time} ->
        {:noreply,
         socket
         |> put_flash(:info, "Call time set for #{call_time.user_id |> owner_name(socket)}.")
         |> assign_roster_and_forms()}

      {:error, changeset} ->
        {:noreply,
         socket
         |> put_flash(:error, "That call time could not be saved.")
         |> assign(call_time_form: to_form(changeset, as: :call_time))}
    end
  end

  def handle_event("start_call_edit", %{"id" => id}, socket) do
    case Rehearsals.get_call_time(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That call time no longer exists.")}

      call_time ->
        {:noreply,
         assign(socket,
           call_edit_id: id,
           call_edit_form: to_form(Rehearsals.change_call_time(call_time), as: :call_time)
         )}
    end
  end

  def handle_event("cancel_call_edit", _params, socket) do
    {:noreply, assign(socket, call_edit_id: nil)}
  end

  def handle_event("update_call_time", %{"call_time_id" => id, "call_time" => params}, socket) do
    case Rehearsals.get_call_time(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That call time no longer exists.")}

      call_time ->
        case Rehearsals.update_call_time(call_time, %{
               "call_time" => params["call_time"],
               "notes" => params["notes"]
             }) do
          {:ok, _updated} ->
            socket =
              socket
              |> put_flash(:info, "Call time updated.")
              |> assign(call_edit_id: nil)

            {:noreply, assign_roster_and_forms(socket)}

          {:error, changeset} ->
            {:noreply,
             assign(socket,
               call_edit_id: id,
               call_edit_form: to_form(changeset, as: :call_time)
             )}
        end
    end
  end

  def handle_event("delete_call_time", %{"id" => id}, socket) do
    case Rehearsals.get_call_time(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That call time no longer exists.")}

      call_time ->
        {:ok, _deleted} = Rehearsals.delete_call_time(call_time)

        socket =
          socket
          |> put_flash(:info, "Call time removed.")
          |> assign(call_edit_id: nil)

        {:noreply, assign_roster_and_forms(socket)}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@rehearsal.production} active={:rehearsals} />
      </:subnav>

      <.back_link
        to={~p"/productions/#{@rehearsal.production_id}/rehearsals"}
        label="All rehearsals"
      />

      <.page_header
        eyebrow={"#{@rehearsal.production.title} · #{Format.day_label(@rehearsal.date)}"}
        title="Call sheet"
        lede={"#{Format.time_range(@rehearsal.start_time, @rehearsal.end_time)} at #{@rehearsal.location}"}
        size="lg"
      >
        <:actions>
          <button type="button" class="btn btn--secondary" phx-click="start_edit">
            <.icon name="pencil" size="16" /> Edit rehearsal
          </button>
          <button
            type="button"
            class="btn btn--danger"
            phx-click="delete_rehearsal"
            data-confirm={"Delete the rehearsal on #{Format.date(@rehearsal.date)} and all of its call times?"}
          >
            <.icon name="trash" size="16" /> Delete
          </button>
        </:actions>
      </.page_header>

      <section :if={@editing} class="panel">
        <div class="panel__head"><h2 class="panel__title">Rehearsal details</h2></div>
        <div class="panel__body">
          <.form
            for={@rehearsal_form}
            id="rehearsal-edit-form"
            phx-change="validate"
            phx-submit="save_rehearsal"
            class="stack"
          >
            <.form_errors form={@rehearsal_form} />
            <div class="form-grid form-grid--two">
              <.input field={@rehearsal_form[:date]} type="date" label="Date" />
              <.input field={@rehearsal_form[:start_time]} type="time" label="Start time" />
              <.input field={@rehearsal_form[:end_time]} type="time" label="End time" />
              <.input field={@rehearsal_form[:location]} type="text" label="Location" maxlength="120" />
              <.input
                field={@rehearsal_form[:notes]}
                type="textarea"
                label="Notes"
                class="field--wide"
                rows="3"
                maxlength="1000"
              />
            </div>
            <div class="form-actions">
              <.button type="submit" variant="primary" phx-disable-with="Saving…">
                Save rehearsal
              </.button>
              <button type="button" class="btn btn--secondary" phx-click="cancel_edit">Cancel</button>
            </div>
          </.form>
        </div>
      </section>

      <div class="grid-metrics">
        <.metric label="Called" value={length(@call_times)} hint="with a call time" />
        <.metric label="Roster" value={length(@roster)} hint="on the production" />
        <.metric
          label="Not called"
          value={length(@not_called)}
          hint="still to assign"
        />
        <.metric
          label="Rehearsal block"
          value={Format.time_range(@rehearsal.start_time, @rehearsal.end_time)}
          hint={Format.day_label(@rehearsal.date)}
        />
      </div>

      <div class="split section">
        <section class="panel">
          <div class="panel__head">
            <h2 class="panel__title">Call times</h2>
            <span class="muted small">Sorted by call time</span>
          </div>

          <div :if={@call_times == []} class="panel__body">
            <.empty_state
              icon_name="clock"
              title="No call times yet"
              message="Give each person their own call time with the form on the right. Cast members see only their own calls."
            />
          </div>

          <div :if={@call_times != []} class="panel__body panel__body--flush">
            <div class="table-wrap">
              <table class="table table--stack">
                <thead>
                  <tr>
                    <th scope="col">Call</th>
                    <th scope="col">Person</th>
                    <th scope="col">Role</th>
                    <th scope="col">Notes</th>
                    <th scope="col"><span class="sr-only">Actions</span></th>
                  </tr>
                </thead>
                <tbody>
                  <tr :for={call_time <- @call_times}>
                    <td data-label="Call" class="tabular table__primary">
                      {Format.time(call_time.call_time)}
                    </td>
                    <td data-label="Person">
                      {call_time.user.name}
                      <div class="muted small">{call_time.user.email}</div>
                    </td>
                    <td data-label="Role">{role_for(call_time.user_id, @roster)}</td>
                    <td data-label="Notes" class="muted">{call_time.notes || "—"}</td>
                    <td>
                      <div class="row-actions">
                        <button
                          type="button"
                          class="btn btn--ghost btn--sm"
                          phx-click="start_call_edit"
                          phx-value-id={call_time.id}
                        >
                          Edit
                        </button>
                        <button
                          type="button"
                          class="btn btn--ghost btn--sm"
                          phx-click="delete_call_time"
                          phx-value-id={call_time.id}
                          data-confirm={"Remove #{call_time.user.name}'s call time?"}
                          aria-label={"Remove #{call_time.user.name}'s call time"}
                        >
                          <.icon name="trash" size="14" />
                        </button>
                      </div>
                    </td>
                  </tr>
                  <tr :if={@call_edit_id && Enum.any?(@call_times, &(&1.id == @call_edit_id))}>
                    <td colspan="5">
                      <.form
                        for={@call_edit_form}
                        id={"edit-call-#{@call_edit_id}"}
                        phx-submit="update_call_time"
                        class="stack"
                      >
                        <input type="hidden" name="call_time_id" value={@call_edit_id} />
                        <.form_errors form={@call_edit_form} />
                        <div class="form-grid form-grid--two">
                          <.input field={@call_edit_form[:call_time]} type="time" label="Call time" />
                          <.input
                            field={@call_edit_form[:notes]}
                            type="text"
                            label="Notes"
                            maxlength="300"
                            class="field--wide"
                          />
                        </div>
                        <div class="form-actions">
                          <.button type="submit" variant="primary" phx-disable-with="Saving…">
                            Save call time
                          </.button>
                          <button type="button" class="btn btn--secondary" phx-click="cancel_call_edit">
                            Cancel
                          </button>
                        </div>
                      </.form>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        </section>

        <div class="stack">
          <section class="panel">
            <div class="panel__head"><h2 class="panel__title">Set a call time</h2></div>
            <div class="panel__body">
              <.form
                for={@call_time_form}
                id="call-time-form"
                phx-change="validate_call_time"
                phx-submit="add_call_time"
                class="stack"
              >
                <.form_errors form={@call_time_form} />

                <.input
                  field={@call_time_form[:user_id]}
                  type="select"
                  label="Person"
                  options={@member_options}
                  hint={
                    if @member_options == [],
                      do: "Everyone on the roster already has a call time for this rehearsal.",
                      else: "Roster members without a call time yet."
                  }
                />
                <.input
                  field={@call_time_form[:call_time]}
                  type="time"
                  label="Call time"
                  hint="Usually shortly before the rehearsal start."
                />
                <.input
                  field={@call_time_form[:notes]}
                  type="text"
                  label="Notes"
                  placeholder="Bring the prop list"
                  maxlength="300"
                />

                <.button
                  type="submit"
                  variant="primary"
                  disabled={@member_options == []}
                  phx-disable-with="Saving…"
                >
                  Add call time
                </.button>
              </.form>
            </div>
          </section>

          <section class="panel">
            <div class="panel__head"><h2 class="panel__title">Rehearsal notes</h2></div>
            <div class="panel__body stack">
              <p>{@rehearsal.notes || "No notes for this rehearsal."}</p>
              <dl class="detail-list">
                <.detail label="Production">{@rehearsal.production.title}</.detail>
                <.detail label="Venue">{@rehearsal.production.venue}</.detail>
                <.detail label="Block">
                  {Format.time_range(@rehearsal.start_time, @rehearsal.end_time)}
                </.detail>
              </dl>
            </div>
          </section>

          <section :if={@not_called != []} class="panel">
            <div class="panel__head"><h2 class="panel__title">Not called yet</h2></div>
            <ul class="panel__body stack">
              <li :for={member <- @not_called} class="cluster between">
                <span>
                  <span class="table__primary">{member.user.name}</span>
                  <span class="muted small"> · {member.role_name}{if member.character_name, do: " · #{member.character_name}"}</span>
                </span>
              </li>
            </ul>
          </section>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp assign_roster_and_forms(socket) do
    rehearsal = socket.assigns.rehearsal
    roster = Productions.list_members(rehearsal.production_id)
    call_times = Rehearsals.list_call_times(rehearsal.id)
    called_ids = MapSet.new(call_times, & &1.user_id)

    not_called = Enum.reject(roster, &MapSet.member?(called_ids, &1.user_id))
    member_options = Enum.map(not_called, &{&1.user.name <> " · " <> &1.role_name, &1.user_id})

    default_user_id =
      case member_options do
        [{_label, id} | _] -> id
        [] -> nil
      end

    call_time_changeset =
      %CallTime{rehearsal_id: rehearsal.id, call_time: rehearsal.start_time, user_id: default_user_id}
      |> Rehearsals.change_call_time(%{})

    assign(socket,
      roster: roster,
      call_times: call_times,
      not_called: not_called,
      member_options: member_options,
      call_time_form: to_form(call_time_changeset, as: :call_time),
      rehearsal_form:
        socket.assigns[:rehearsal_form] ||
          to_form(Rehearsals.change_rehearsal(rehearsal), as: :rehearsal),
      call_edit_id: socket.assigns[:call_edit_id],
      call_edit_form: socket.assigns[:call_edit_form] || to_form(Rehearsals.change_call_time(%CallTime{}), as: :call_time)
    )
  end

  defp role_for(user_id, roster) do
    case Enum.find(roster, &(&1.user_id == user_id)) do
      nil -> "Not on the roster"
      member -> member.role_name <> if(member.character_name, do: " · #{member.character_name}", else: "")
    end
  end

  defp owner_name(user_id, socket) do
    case Enum.find(socket.assigns[:roster] || [], &(&1.user_id == user_id)) do
      nil -> "the cast"
      member -> member.user.name
    end
  end

  defp presence(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp presence(_), do: nil
end
