defmodule StagehandWeb.MyCallsLive.Index do
  @moduledoc """
  A cast member's own upcoming call times. The user id always comes from the
  session, so this screen can only ever show the signed-in person's schedule.
  """

  use StagehandWeb, :live_view

  alias Stagehand.{Productions, Rehearsals}

  @impl true
  def mount(_params, _session, socket) do
    user = socket.assigns.current_user
    calls = Rehearsals.list_calls_for_user(user.id)

    roles =
      user.id
      |> Productions.roster_for_user()
      |> Map.new(&{&1.production_id, &1})

    {:ok,
     assign(socket,
       page_title: "My calls",
       calls: calls,
       next_call: List.first(calls),
       roles: roles
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:my_calls}>
      <.page_header
        eyebrow={"Call sheet for #{@current_user.name}"}
        title="My calls"
        lede="Every rehearsal you are called to, with your own call time. Nobody else's schedule appears on this page."
        size="lg"
      >
        <:actions>
          <a class="btn btn--secondary" href={~p"/dashboard"}>Back to dashboard</a>
        </:actions>
      </.page_header>

      <section :if={@next_call} class="panel">
        <div class="panel__head">
          <h2 class="panel__title">Next call</h2>
          <span class="eyebrow">{Format.day_label(@next_call.rehearsal.date)}</span>
        </div>
        <div class="panel__body stack">
          <div class="grid-metrics">
            <.metric label="Call time" value={Format.time(@next_call.call_time)} hint="be ready by" />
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
            <.detail label="Role">{role_line(@next_call, @roles)}</.detail>
            <.detail label="Notes">{@next_call.notes || "No extra notes for this call."}</.detail>
          </dl>
        </div>
      </section>

      <section :if={@calls == []} class="section">
        <.empty_state
          icon_name="clock"
          title="No call times on the books"
          message="Stage management has not called you to anything upcoming. Check back later, or contact the stage manager directly to ask about the next session."
        >
          <:action>
            <a class="btn btn--secondary" href={~p"/productions"}>See the productions</a>
          </:action>
        </.empty_state>
      </section>

      <section :if={@calls != []} class="section panel">
        <div class="panel__head">
          <h2 class="panel__title">All upcoming calls</h2>
          <span class="muted small">{Format.count_label(length(@calls), "call")}</span>
        </div>
        <div class="panel__body panel__body--flush">
          <div class="table-wrap">
            <table class="table table--stack">
              <thead>
                <tr>
                  <th scope="col">Date</th>
                  <th scope="col">Your call</th>
                  <th scope="col">Rehearsal</th>
                  <th scope="col">Production</th>
                  <th scope="col">Where</th>
                  <th scope="col">Notes</th>
                </tr>
              </thead>
              <tbody>
                <tr :for={call <- @calls}>
                  <td data-label="Date">{Format.day_label(call.rehearsal.date)}</td>
                  <td data-label="Your call" class="tabular table__primary">
                    {Format.time(call.call_time)}
                  </td>
                  <td data-label="Rehearsal" class="tabular">
                    {Format.time_range(call.rehearsal.start_time, call.rehearsal.end_time)}
                  </td>
                  <td data-label="Production">
                    {call.rehearsal.production.title}
                    <div class="muted small">{role_line(call, @roles)}</div>
                  </td>
                  <td data-label="Where">{call.rehearsal.location}</td>
                  <td data-label="Notes" class="muted">{call.notes || "—"}</td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>
      </section>

      <section :if={@calls != []} class="section panel">
        <div class="panel__head"><h2 class="panel__title">If something changes</h2></div>
        <div class="panel__body">
          <p class="muted small">
            Call times are set by stage management. If you cannot make a call, contact the stage
            manager directly — Stagehand does not send email or text reminders.
          </p>
        </div>
      </section>
    </Layouts.app>
    """
  end

  defp role_line(call, roles) do
    case Map.get(roles, call.rehearsal.production_id) do
      nil ->
        "Cast"

      member ->
        member.role_name <>
          if(member.character_name, do: " · #{member.character_name}", else: "")
    end
  end
end
