defmodule StagehandWeb.CastLive.Index do
  @moduledoc "The production's cast roster: who is on the show and as what."

  use StagehandWeb, :live_view

  alias Stagehand.{Accounts, Productions, Repo}
  alias Stagehand.Productions.ProductionMember

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Productions.get_production(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "That production no longer exists.")
         |> push_navigate(to: "/productions")}

      production ->
        socket =
          socket
          |> assign(page_title: "Cast · #{production.title}", production: production)
          |> assign_roster()

        {:ok, socket}
    end
  end

  @impl true
  def handle_event("validate", %{"member" => params}, socket) do
    changeset =
      %ProductionMember{production_id: socket.assigns.production.id}
      |> Productions.change_member(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset, as: :member))}
  end

  def handle_event("add_member", %{"member" => params}, socket) do
    case Productions.add_member(
           socket.assigns.production.id,
           params["user_id"],
           params["role_name"],
           presence(params["character_name"])
         ) do
      {:ok, member} ->
        {:noreply,
         socket
         |> put_flash(:info, "#{member.role_name} added to the roster.")
         |> assign_roster()}

      {:error, changeset} ->
        {:noreply,
         socket
         |> put_flash(:error, "That person could not be added.")
         |> assign(form: to_form(changeset, as: :member))}
    end
  end

  def handle_event("remove_member", %{"id" => id}, socket) do
    case Repo.get(ProductionMember, id) do
      %ProductionMember{production_id: production_id} = member
      when production_id == socket.assigns.production.id ->
        {:ok, _member} = Productions.remove_member(member)

        {:noreply,
         socket
         |> put_flash(:info, "Removed from the roster.")
         |> assign_roster()}

      _ ->
        {:noreply,
         put_flash(socket, :error, "That roster entry is not part of this production.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:cast} />
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}"} label={@production.title} />

      <.page_header
        eyebrow="Cast roster"
        title="Who is on the show"
        lede="Add everyone who needs a call time. Individual call times are set per rehearsal on the call sheet."
      />

      <div class="split">
        <section class="panel">
          <div class="panel__head">
            <h2 class="panel__title">Roster</h2>
            <span class="muted small">{Format.count_label(length(@members), "person")}</span>
          </div>

          <div :if={@members == []} class="panel__body">
            <.empty_state
              icon_name="users"
              title="Nobody on the roster yet"
              message="Add the cast and crew for this production. Each person gets a production role, and performers get a character. Add them with the form on the right."
            />
          </div>

          <div :if={@members != []} class="panel__body panel__body--flush">
            <div class="table-wrap">
              <table class="table table--stack">
                <thead>
                  <tr>
                    <th scope="col">Person</th>
                    <th scope="col">Role</th>
                    <th scope="col">Character</th>
                    <th scope="col"><span class="sr-only">Actions</span></th>
                  </tr>
                </thead>
                <tbody>
                  <tr :for={member <- @members}>
                    <td data-label="Person">
                      <span class="table__primary">{member.user.name}</span>
                      <div class="muted small">{member.user.email}</div>
                    </td>
                    <td data-label="Role">{member.role_name}</td>
                    <td data-label="Character">{member.character_name || "—"}</td>
                    <td>
                      <div class="row-actions">
                        <button
                          type="button"
                          class="btn btn--ghost btn--sm"
                          phx-click="remove_member"
                          phx-value-id={member.id}
                          data-confirm={"Remove #{member.user.name} from this production's roster?"}
                        >
                          Remove
                        </button>
                      </div>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        </section>

        <section class="panel">
          <div class="panel__head"><h2 class="panel__title">Add to the roster</h2></div>
          <div class="panel__body">
            <.form for={@form} id="member-form" phx-change="validate" phx-submit="add_member" class="stack">
              <.form_errors form={@form} />

              <.input
                field={@form[:user_id]}
                type="select"
                label="Person"
                options={@user_options}
                hint="Only people who are not already on this roster are listed."
              />
              <.input
                field={@form[:role_name]}
                type="select"
                label="Production role"
                options={ProductionMember.role_name_options()}
              />
              <.input
                field={@form[:character_name]}
                type="text"
                label="Character"
                placeholder="Puck"
                maxlength="80"
                autocomplete="off"
                hint="Leave blank for crew and non-performing roles."
              />

              <.button type="submit" variant="primary" phx-disable-with="Adding…">
                Add to roster
              </.button>
            </.form>

            <p :if={@user_options == []} class="muted small">
              Everyone with a Stagehand account is already on this roster.
              <a class="link-accent" href="/sign-up">Create another account</a>
            </p>
          </div>
        </section>
      </div>
    </Layouts.app>
    """
  end

  defp assign_roster(socket) do
    production = socket.assigns.production
    members = Productions.list_members(production.id)
    rostered_ids = MapSet.new(members, & &1.user_id)

    available =
      Accounts.list_users()
      |> Enum.reject(&MapSet.member?(rostered_ids, &1.id))

    options = Enum.map(available, &{&1.name <> " · " <> &1.email, &1.id})

    default_user_id =
      case options do
        [{_label, id} | _] -> id
        [] -> nil
      end

    changeset =
      %ProductionMember{production_id: production.id, user_id: default_user_id, role_name: "Actor"}
      |> Productions.change_member(%{})

    assign(socket,
      members: members,
      user_options: options,
      form: to_form(changeset, as: :member)
    )
  end

  defp presence(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp presence(_), do: nil
end
