defmodule StagehandWeb.ProductionLive.Show do
  @moduledoc """
  The production workspace: one screen that summarises the show and navigates to
  props, cue sheets, rehearsals and the cast roster. Cast members see the same
  workspace read-only.
  """

  use StagehandWeb, :live_view

  alias Stagehand.{CueSheets, Productions, Props, Rehearsals}

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Productions.get_production_with_details(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "That production no longer exists.")
         |> push_navigate(to: "/productions")}

      production ->
        {:ok,
         assign(socket,
           page_title: production.title,
           production: production,
           is_admin: socket.assigns.current_user.role == "admin",
           prop_counts: Props.status_counts(production.id),
           prop_total: Props.total_quantity(production.id),
           cue_summary: CueSheets.summary(production.id),
           upcoming: Rehearsals.upcoming_rehearsals(production.id, 4),
           cast: Productions.list_members(production.id)
         )}
    end
  end

  @impl true
  def handle_event("archive", _params, socket) do
    case Productions.archive_production(socket.assigns.production) do
      {:ok, production} ->
        {:noreply,
         socket
         |> put_flash(:info, "“#{production.title}” archived.")
         |> push_navigate(to: "/productions")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "The production could not be archived.")}
    end
  end

  def handle_event("delete", _params, socket) do
    case Productions.delete_production(socket.assigns.production) do
      {:ok, _production} ->
        {:noreply,
         socket
         |> put_flash(:info, "Production deleted, along with its props, cue sheets and calls.")
         |> push_navigate(to: "/productions")}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "The production could not be deleted.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:overview} admin={@is_admin} />
        <span class="muted small">{Format.date_range(@production.start_date, @production.end_date)}</span>
      </:subnav>

      <.back_link to={~p"/productions"} label="All productions" />

      <.page_header
        eyebrow={"#{@production.venue} · #{@production.playwright}"}
        title={@production.title}
        size="lg"
      >
        <:actions>
          <.pill
            tone={Format.production_tone(@production.status)}
            label={@production.status}
            icon_name="clock"
          />
          <a :if={@is_admin} class="btn btn--secondary" href={~p"/productions/#{@production.id}/edit"}>
            <.icon name="pencil" size="16" /> Edit
          </a>
          <button
            :if={@is_admin and @production.status != "closed"}
            type="button"
            class="btn btn--ghost"
            phx-click="archive"
            data-confirm="Archive this production? It stays in the list with the status “closed”."
          >
            <.icon name="archive" size="16" /> Archive
          </button>
          <button
            :if={@is_admin}
            type="button"
            class="btn btn--danger"
            phx-click="delete"
            data-confirm="Delete this production and everything in it? This cannot be undone."
          >
            <.icon name="trash" size="16" /> Delete
          </button>
        </:actions>
      </.page_header>

      <div class="grid-metrics">
        <.metric label="Props" value={@prop_total} hint={Format.count_label(length(@production.props), "line")} />
        <.metric label="Cue sheets" value={@cue_summary.sheets} hint={Format.count_label(@cue_summary.cues, "cue")} />
        <.metric label="Rehearsals" value={length(@production.rehearsals)} hint="scheduled" />
        <.metric label="Cast" value={length(@cast)} hint="on the roster" />
      </div>

      <div class="split section">
        <div class="stack">
          <section class="panel">
            <div class="panel__head">
              <h2 class="panel__title">Next rehearsals</h2>
              <a
                :if={@is_admin}
                class="btn btn--secondary btn--sm"
                href={~p"/productions/#{@production.id}/rehearsals/new"}
              >
                <.icon name="plus" size="14" /> Schedule rehearsal
              </a>
            </div>

            <div :if={@upcoming == []} class="panel__body">
              <p class="muted small">
                No rehearsals scheduled yet.
                <a :if={@is_admin} class="link-accent" href={~p"/productions/#{@production.id}/rehearsals"}>
                  Open the rehearsal list
                </a>
                <span :if={!@is_admin}>Stage management will post the schedule here.</span>
              </p>
            </div>

            <div :if={@upcoming != []} class="panel__body panel__body--flush">
              <div class="table-wrap">
                <table class="table table--stack">
                  <thead>
                    <tr>
                      <th scope="col">Date</th>
                      <th scope="col">Block</th>
                      <th scope="col">Location</th>
                      <th scope="col" class="num">Calls</th>
                      <th scope="col"><span class="sr-only">Actions</span></th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr :for={rehearsal <- @upcoming}>
                      <td data-label="Date" class="table__primary">{Format.day_label(rehearsal.date)}</td>
                      <td data-label="Block" class="tabular">
                        {Format.time_range(rehearsal.start_time, rehearsal.end_time)}
                      </td>
                      <td data-label="Location">{rehearsal.location}</td>
                      <td data-label="Calls" class="num">{rehearsal.call_count}</td>
                      <td>
                        <div class="row-actions">
                          <a class="btn btn--ghost btn--sm" href={~p"/rehearsals/#{rehearsal.id}/call-times"}>
                            Call sheet
                          </a>
                        </div>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>

          <section class="panel">
            <div class="panel__head">
              <h2 class="panel__title">Props</h2>
              <a
                :if={@is_admin}
                class="btn btn--secondary btn--sm"
                href={~p"/productions/#{@production.id}/props"}
              >
                Open inventory
              </a>
            </div>
            <div class="panel__body">
              <p :if={@prop_total == 0} class="muted small">
                No props tracked for this production yet.
                <a :if={@is_admin} class="link-accent" href={~p"/productions/#{@production.id}/props/new"}>
                  Add the first prop
                </a>
              </p>
              <div :if={@prop_total > 0} class="grid-metrics">
                <.metric
                  :for={status <- Stagehand.Props.Prop.statuses()}
                  label={Stagehand.Props.Prop.status_label(status)}
                  value={Map.get(@prop_counts, status, 0)}
                />
              </div>
            </div>
          </section>
        </div>

        <div class="stack">
          <section class="panel">
            <div class="panel__head">
              <h2 class="panel__title">Production details</h2>
              <a :if={@is_admin} class="small link-accent" href={~p"/productions/#{@production.id}/edit"}>
                Edit
              </a>
            </div>
            <div class="panel__body">
              <dl class="detail-list">
                <.detail label="Playwright">{@production.playwright || "Not credited"}</.detail>
                <.detail label="Venue">{@production.venue}</.detail>
                <.detail label="Opening">{Format.date(@production.start_date)}</.detail>
                <.detail label="Closing">{Format.date(@production.end_date)}</.detail>
                <.detail label="Status">{@production.status}</.detail>
                <.detail label="Notes">
                  {@production.description || "No production notes yet."}
                </.detail>
              </dl>
            </div>
          </section>

          <section class="panel">
            <div class="panel__head">
              <h2 class="panel__title">Cue sheets</h2>
              <a
                :if={@is_admin}
                class="btn btn--secondary btn--sm"
                href={~p"/productions/#{@production.id}/cue-sheets"}
              >
                All cue sheets
              </a>
            </div>
            <div :if={@production.cue_sheets == []} class="panel__body muted small">
              No cue sheets yet.
              <a :if={@is_admin} class="link-accent" href={~p"/productions/#{@production.id}/cue-sheets/new"}>
                Create the first cue sheet
              </a>
            </div>
            <ul :if={@production.cue_sheets != []} class="panel__body stack">
              <li :for={sheet <- Enum.take(@production.cue_sheets, 4)} class="stack tight">
                <a class="link-accent" href={~p"/cue-sheets/#{sheet.id}"}>{sheet.name}</a>
                <span class="muted small">{sheet.description || "No description"}</span>
              </li>
            </ul>
          </section>

          <section class="panel">
            <div class="panel__head">
              <h2 class="panel__title">Cast</h2>
              <a
                :if={@is_admin}
                class="btn btn--secondary btn--sm"
                href={~p"/productions/#{@production.id}/cast"}
              >
                Roster
              </a>
            </div>
            <div :if={@cast == []} class="panel__body muted small">
              Nobody is on the roster yet.
              <span :if={@is_admin}>Add cast members so you can assign call times.</span>
            </div>
            <ul :if={@cast != []} class="panel__body stack">
              <li :for={member <- Enum.take(@cast, 6)} class="cluster between">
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
end
