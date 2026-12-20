defmodule StagehandWeb.DashboardLive.Index do
  @moduledoc """
  Role-aware landing screen. Stage management gets the whole workspace summary;
  cast members get their next call and the productions they are on — never
  anyone else's schedule.
  """

  use StagehandWeb, :live_view

  alias Stagehand.{CueSheets, Props, Productions, Rehearsals}

  @impl true
  def mount(_params, _session, socket) do
    case socket.assigns.current_user do
      %{role: "admin"} = user -> {:ok, admin_dashboard(socket, user)}
      user -> {:ok, cast_dashboard(socket, user)}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:dashboard}>
      <div :if={@current_user.role == "admin"}>
        <.page_header
          eyebrow={"Stage management as #{@current_user.name}"}
          title="Dashboard"
          lede="What is coming up in the rehearsal room, what is in the prop store, and which cue sheets are ready to run."
          size="lg"
        >
          <:actions>
            <a class="btn btn--primary" href={~p"/productions/new"}>
              <.icon name="plus" size="16" /> New production
            </a>
            <a class="btn btn--secondary" href={~p"/productions"}>All productions</a>
          </:actions>
        </.page_header>

        <div class="grid-metrics">
          <.metric label="Productions" value={@production_count} hint="on the books" />
          <.metric label="Props tracked" value={@prop_total} hint="total items" />
          <.metric label="Cues written" value={@cue_total} hint="lighting + sound" />
          <.metric label="Upcoming calls" value={length(@upcoming)} hint="next rehearsals" />
        </div>

        <div class="split section">
          <div class="stack">
            <section class="panel">
              <div class="panel__head">
                <h2 class="panel__title">Upcoming rehearsals</h2>
                <a class="small link-accent" href={~p"/productions"}>Open a production</a>
              </div>
              <div :if={@upcoming == []} class="panel__body">
                <.empty_state
                  icon_name="calendar"
                  title="No rehearsals scheduled"
                  message="Open a production and schedule the first rehearsal to fill the call sheet."
                >
                  <:action>
                    <a class="btn btn--primary" href={~p"/productions"}>Pick a production</a>
                  </:action>
                </.empty_state>
              </div>
              <div :if={@upcoming != []} class="panel__body panel__body--flush">
                <div class="table-wrap">
                  <table class="table table--stack">
                    <thead>
                      <tr>
                        <th scope="col">Date</th>
                        <th scope="col">Call</th>
                        <th scope="col">Production</th>
                        <th scope="col">Location</th>
                        <th scope="col" class="num">Roster</th>
                        <th scope="col"><span class="sr-only">Actions</span></th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr :for={rehearsal <- @upcoming}>
                        <td data-label="Date" class="table__primary">
                          {Format.day_label(rehearsal.date)}
                        </td>
                        <td data-label="Call" class="tabular">
                          {Format.time_range(rehearsal.start_time, rehearsal.end_time)}
                        </td>
                        <td data-label="Production">{rehearsal.production.title}</td>
                        <td data-label="Location">{rehearsal.location}</td>
                        <td data-label="Roster" class="num">{rehearsal.call_count}</td>
                        <td>
                          <div class="row-actions">
                            <a
                              class="btn btn--ghost btn--sm"
                              href={~p"/rehearsals/#{rehearsal.id}/call-times"}
                            >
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
                <h2 class="panel__title">Productions</h2>
                <a class="small link-accent" href={~p"/productions"}>View all</a>
              </div>
              <div :if={@productions == []} class="panel__body">
                <.empty_state
                  icon_name="sheet"
                  title="No productions yet"
                  message="A production is the workspace that holds props, cue sheets and rehearsals."
                >
                  <:action>
                    <a class="btn btn--primary" href={~p"/productions/new"}>
                      Create the first production
                    </a>
                  </:action>
                </.empty_state>
              </div>
              <div :if={@productions != []} class="panel__body panel__body--flush">
                <div class="table-wrap">
                  <table class="table table--stack">
                    <thead>
                      <tr>
                        <th scope="col">Production</th>
                        <th scope="col">Venue</th>
                        <th scope="col">Dates</th>
                        <th scope="col">Status</th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr :for={production <- @productions}>
                        <td data-label="Production">
                          <a
                            class="table__primary link-accent"
                            href={~p"/productions/#{production.id}"}
                          >
                            {production.title}
                          </a>
                          <div class="muted small">{production.playwright}</div>
                        </td>
                        <td data-label="Venue">{production.venue}</td>
                        <td data-label="Dates">
                          {Format.date_range(production.start_date, production.end_date)}
                        </td>
                        <td data-label="Status">
                          <.pill
                            tone={Format.production_tone(production.status)}
                            label={production.status}
                          />
                        </td>
                      </tr>
                    </tbody>
                  </table>
                </div>
              </div>
            </section>
          </div>

          <div class="stack">
            <section class="panel">
              <div class="panel__head"><h2 class="panel__title">Prop status</h2></div>
              <div class="panel__body stack">
                <p :if={@prop_total == 0} class="muted small">
                  No props tracked yet — open a production to start the inventory.
                </p>
                <div :for={status <- Stagehand.Props.Prop.statuses()} class="cluster between">
                  <.pill
                    tone={Format.prop_tone(status)}
                    label={Stagehand.Props.Prop.status_label(status)}
                  />
                  <span class="tabular">{Map.get(@prop_counts, status, 0)}</span>
                </div>
                <a class="small link-accent" href={~p"/productions"}>Manage prop inventory</a>
              </div>
            </section>

            <section class="panel">
              <div class="panel__head"><h2 class="panel__title">Cue sheets</h2></div>
              <div :if={@cue_sheets == []} class="panel__body muted small">
                No cue sheets yet — build one per act inside a production.
              </div>
              <ul :if={@cue_sheets != []} class="panel__body stack">
                <li :for={sheet <- @cue_sheets} class="stack tight">
                  <a class="link-accent" href={~p"/cue-sheets/#{sheet.id}"}>{sheet.name}</a>
                  <span class="muted small">
                    {sheet.production.title} · {Format.count_label(sheet.cue_count, "cue")} across {Format.count_label(
                      sheet.scene_count,
                      "scene"
                    )}
                  </span>
                  <a class="small muted" href={~p"/cue-sheets/#{sheet.id}/run"}>Run this sheet →</a>
                </li>
              </ul>
            </section>

            <section class="panel">
              <div class="panel__head"><h2 class="panel__title">Quick links</h2></div>
              <div class="panel__body stack">
                <a class="link-accent" href={~p"/productions"}>All productions</a>
                <a class="link-accent" href={~p"/my/calls"}>My own calls</a>
                <a class="link-accent" href={~p"/productions/new"}>Create a production</a>
              </div>
            </section>
          </div>
        </div>
      </div>

      <div :if={@current_user.role != "admin"}>
        <.page_header
          eyebrow={"Call sheet for #{@current_user.name}"}
          title="My schedule"
          lede="Your next call time, everything you are called to, and the productions you are on."
          size="lg"
        >
          <:actions>
            <a class="btn btn--primary" href={~p"/my/calls"}>All my call times</a>
          </:actions>
        </.page_header>

        <section :if={@next_call} class="panel">
          <div class="panel__head">
            <h2 class="panel__title">Next call</h2>
            <span class="eyebrow">{Format.day_label(@next_call.rehearsal.date)}</span>
          </div>
          <div class="panel__body stack">
            <div class="grid-metrics">
              <.metric
                label="Call time"
                value={Format.time(@next_call.call_time)}
                hint="arrive ready"
              />
              <.metric
                label="Rehearsal"
                value={Format.time_range(@next_call.rehearsal.start_time, @next_call.rehearsal.end_time)}
                hint="scheduled block"
              />
              <.metric
                label="Production"
                value={@next_call.rehearsal.production.title}
                hint={@next_call.rehearsal.production.venue}
              />
            </div>
            <dl class="detail-list">
              <.detail label="Where">{@next_call.rehearsal.location}</.detail>
              <.detail label="Notes">{@next_call.notes || "No extra notes for this call."}</.detail>
            </dl>
            <p class="muted small">
              Call times are set by stage management. Contact them directly if you cannot make it.
            </p>
          </div>
        </section>

        <section :if={is_nil(@next_call)} class="section">
          <.empty_state
            icon_name="calendar"
            title="No calls on the books"
            message="You are not called to anything upcoming. Check back once stage management posts the next call sheet."
          >
            <:action>
              <a class="btn btn--secondary" href={~p"/productions"}>See productions</a>
            </:action>
          </.empty_state>
        </section>

        <div class="split section">
          <section class="panel">
            <div class="panel__head">
              <h2 class="panel__title">Upcoming call times</h2>
              <a class="small link-accent" href={~p"/my/calls"}>Full list</a>
            </div>
            <div :if={@calls == []} class="panel__body muted small">
              Nothing scheduled yet. Stage management posts call times before each rehearsal.
            </div>
            <div :if={@calls != []} class="panel__body panel__body--flush">
              <div class="table-wrap">
                <table class="table table--stack">
                  <thead>
                    <tr>
                      <th scope="col">Date</th>
                      <th scope="col">Call</th>
                      <th scope="col">Production</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr :for={call <- @calls}>
                      <td data-label="Date">{Format.day_label(call.rehearsal.date)}</td>
                      <td data-label="Call" class="tabular table__primary">
                        {Format.time(call.call_time)}
                      </td>
                      <td data-label="Production">
                        {call.rehearsal.production.title}
                        <div class="muted small">{call.rehearsal.location}</div>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>

          <section class="panel">
            <div class="panel__head"><h2 class="panel__title">Productions I am on</h2></div>
            <div :if={@roster == []} class="panel__body muted small">
              You are not on a production roster yet. Stage management adds cast to each show.
            </div>
            <ul :if={@roster != []} class="panel__body stack">
              <li :for={member <- @roster} class="stack tight">
                <a class="link-accent" href={~p"/productions/#{member.production.id}"}>
                  {member.production.title}
                </a>
                <span class="muted small">
                  {member.role_name}{if member.character_name,
                    do: " · #{member.character_name}"} · {Format.date_range(
                    member.production.start_date,
                    member.production.end_date
                  )}
                </span>
              </li>
            </ul>
          </section>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp admin_dashboard(socket, user) do
    productions = Productions.list_productions()

    assign(socket,
      page_title: "Dashboard",
      role: "admin",
      user: user,
      productions: productions,
      production_count: length(productions),
      upcoming: Rehearsals.list_upcoming_rehearsals(5),
      prop_counts: Props.global_status_counts(),
      prop_total: Props.total_all_quantity(),
      cue_total: CueSheets.total_cues(),
      cue_sheets: CueSheets.list_recent_cue_sheets(4)
    )
  end

  defp cast_dashboard(socket, user) do
    calls = Rehearsals.list_calls_for_user(user.id)

    assign(socket,
      page_title: "My schedule",
      role: "cast",
      user: user,
      calls: calls,
      next_call: List.first(calls),
      roster: Productions.roster_for_user(user.id)
    )
  end
end
