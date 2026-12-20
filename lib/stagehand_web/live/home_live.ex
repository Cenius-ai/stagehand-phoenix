defmodule StagehandWeb.HomeLive do
  @moduledoc "Public landing page for signed-out visitors; signed-in users go to the dashboard."

  use StagehandWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    if socket.assigns[:current_user] do
      {:ok, push_navigate(socket, to: "/dashboard")}
    else
      demo = demo_account()

      {:ok,
       assign(socket,
         page_title: "Prop, cue and call-time management for theatre",
         demo: demo,
         stats: public_stats()
       )}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.public flash={@flash} current_user={@current_user}>
      <div class="hero">
        <div class="hero__text">
          <p class="eyebrow">Production management for theatre teams</p>
          <h1 class="display-1">
            Props, cues and<br />call times —<br />in one ledger.
          </h1>
          <p class="lede">
            Stagehand holds everything a stage management team keeps on paper: what props live
            where, which lighting and sound cue fires when, and who is called at what time.
            Runs the dress rehearsal from the same sheet you built.
          </p>
          <div class="cluster">
            <a class="btn btn--primary" href="/sign-in">Sign in<span aria-hidden="true"> →</span></a>
            <a class="btn btn--secondary" href="/sign-up">Create an account</a>
          </div>

          <div class="feature-list">
            <div class="feature">
              <span class="eyebrow">Inventory</span>
              <h2 class="feature__title">Props by production</h2>
              <p class="muted small">
                Track every hand prop, set dressing piece and practical — status, location,
                quantity, and who has it checked out right now.
              </p>
            </div>
            <div class="feature">
              <span class="eyebrow">Paperwork</span>
              <h2 class="feature__title">Cue sheets that run</h2>
              <p class="muted small">
                Scene-by-scene lighting and sound cues with standby text, then a live run mode
                that advances one cue at a time on the GO key.
              </p>
            </div>
            <div class="feature">
              <span class="eyebrow">Calls</span>
              <h2 class="feature__title">Rehearsal call times</h2>
              <p class="muted small">
                Schedule rehearsals, then give each cast member their own call time. Cast see
                only their own calls, with production context.
              </p>
            </div>
          </div>
        </div>

        <aside class="panel">
          <div class="panel__head"><h2 class="panel__title">Try the demo</h2></div>
          <div class="panel__body stack">
            <div class="demo-hint">
              <span class="eyebrow">Demo stage management account</span>
              <code>Demo: {@demo.email} / {@demo.password}</code>
              <span class="muted small">Seeded with one production, props, a cue sheet and call times.</span>
            </div>
            <a class="btn btn--primary" href="/sign-in">Open the workspace</a>
          </div>
        </aside>
      </div>

      <section class="section">
        <div class="section__head">
          <h2 class="section__title">Seeded demo workspace</h2>
          <p class="muted small">Everything below is already in the database.</p>
        </div>
        <div class="grid-metrics">
          <.metric label="Productions" value={@stats.productions} />
          <.metric label="Props tracked" value={@stats.props} />
          <.metric label="Cues written" value={@stats.cues} />
          <.metric label="Rehearsals" value={@stats.rehearsals} />
        </div>
      </section>
    </Layouts.public>
    """
  end

  defp demo_account, do: Application.get_env(:stagehand, :demo_account, %{})

  defp public_stats do
    %{
      productions: length(Stagehand.Productions.list_productions()),
      props: Stagehand.Props.total_all_quantity(),
      cues: Stagehand.CueSheets.total_cues(),
      rehearsals: Stagehand.Rehearsals.total_rehearsals()
    }
  rescue
    _error -> %{productions: 0, props: 0, cues: 0, rehearsals: 0}
  end
end
