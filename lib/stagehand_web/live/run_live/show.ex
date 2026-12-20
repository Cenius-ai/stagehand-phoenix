defmodule StagehandWeb.RunLive.Show do
  @moduledoc """
  Live GO run mode: step through the cue sheet one cue at a time on the GO key,
  with the current cue, the standby for the next one, a run timer and an end-of-run
  summary. Nothing is sent to hardware — this is the operator's paper trail.
  """

  use StagehandWeb, :live_view

  alias Stagehand.{CueSheets, Productions}
  alias Stagehand.CueSheets.Cue

  # Two events must never fire one GO: the window keydown and a click on the
  # focused GO button can arrive together, and monotonic time can be negative,
  # so "no action yet" is tracked as nil rather than 0.
  @debounce_ms 150

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case CueSheets.get_cue_sheet_with_scenes(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "That cue sheet no longer exists.")
         |> push_navigate(to: "/productions")}

      cue_sheet ->
        if connected?(socket), do: :timer.send_interval(1_000, self(), :tick)

        production = Productions.get_production!(cue_sheet.production_id)
        cues = CueSheets.ordered_cues(cue_sheet)

        {:ok,
         assign(socket,
           page_title: "Run · #{cue_sheet.name}",
           cue_sheet: cue_sheet,
           production: production,
           cues: cues,
           index: -1,
           started_at: nil,
           elapsed: 0,
           ended: false,
           at_end: false,
           last_action_at: nil
         )}
    end
  end

  @impl true
  def handle_event("go", _params, socket), do: {:noreply, go(socket)}
  def handle_event("back", _params, socket), do: {:noreply, back(socket)}
  def handle_event("end_run", _params, socket), do: {:noreply, end_run(socket)}
  def handle_event("restart", _params, socket), do: {:noreply, restart(socket)}

  def handle_event("key", %{"key" => key}, socket) do
    case key do
      key when key in [" ", "Enter", "Spacebar"] -> {:noreply, go(socket)}
      "ArrowLeft" -> {:noreply, back(socket)}
      "Backspace" -> {:noreply, back(socket)}
      _other -> {:noreply, socket}
    end
  end

  def handle_event("key", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_info(:tick, socket) do
    {:noreply, assign(socket, elapsed: elapsed_seconds(socket.assigns))}
  end

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns,
        current: current_cue(assigns),
        next: next_cue(assigns),
        position: if(assigns.index < 0, do: 0, else: assigns.index + 1)
      )

    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.cue_sheet_nav cue_sheet={@cue_sheet} production={@production} active={:run} />
        <span class="muted small">{@production.title} · {@cue_sheet.name}</span>
      </:subnav>

      <div
        id="run-root"
        phx-window-keydown="key"
        class="stack"
      >
        <div :if={@cues == []}>
          <.empty_state
            icon_name="sheet"
            title="This cue sheet has no cues to run"
            message="Add scenes and cues in the editor first — the run mode advances through the cues in order."
          >
            <:action>
              <a class="btn btn--primary" href={~p"/cue-sheets/#{@cue_sheet.id}"}>
                Open the editor
              </a>
            </:action>
          </.empty_state>
        </div>

        <div :if={@cues != []} class="run">
          <div class="run__stage">
            <div class="cluster between">
              <span class="eyebrow">Live run</span>
              <span class="cluster">
                <span class="timer" aria-label="Elapsed run time">{Format.elapsed(@elapsed)}</span>
                <span class="muted small tabular">
                  {if @ended, do: "ended", else: "cue #{@position} of #{length(@cues)}"}
                </span>
              </span>
            </div>

            <div class="run__now">
              <span class="eyebrow">{if @index < 0, do: "Standing by", else: "Now"}</span>
              <span class="run__cue-number">{cue_label(@current)}</span>
              <div :if={@current} class="cluster">
                <.pill
                  tone={Format.cue_tone(@current.cue_type)}
                  label={Cue.type_label(@current.cue_type)}
                  icon_name={Format.cue_type_icon(@current.cue_type)}
                />
                <span class="muted small">
                  Scene {@current.scene.number} · {@current.scene.title}
                </span>
              </div>
              <p :if={@current} class="lede">{@current.description}</p>
              <p :if={@current && @current.standby_text} class="muted">
                Standby: {@current.standby_text}
              </p>
            </div>

            <div class="run__next">
              <span class="eyebrow">Next</span>
              <p :if={@next}>
                <span class="table__primary tabular">{@next.cue_number}</span>
                <span class="muted"> · {@next.description}</span>
              </p>
              <p :if={is_nil(@next)} class="muted">End of the sheet — nothing further to call.</p>
            </div>

            <div class="run__controls">
              <button type="button" class="btn btn--primary" phx-click="go" id="run-go">
                <.icon name="play" size="16" /> GO
              </button>
              <button
                type="button"
                class="btn btn--secondary"
                phx-click="back"
                disabled={@index <= -1 or @ended}
              >
                <.icon name="back" size="16" /> Back
              </button>
              <button
                :if={!@ended}
                type="button"
                class="btn btn--secondary"
                phx-click="end_run"
                disabled={@index < 0}
              >
                End run
              </button>
              <button :if={@ended} type="button" class="btn btn--secondary" phx-click="restart">
                Run again
              </button>
              <a class="btn btn--ghost" href={~p"/cue-sheets/#{@cue_sheet.id}"}>Leave the desk</a>
            </div>

            <p :if={!@ended} class="muted small">
              <span class="kbd">Space</span> or <span class="kbd">Enter</span> fires GO ·
              <span class="kbd">←</span> steps back. Keyboard GO works anywhere on this page.
            </p>
            <p :if={@at_end and !@ended} class="muted small">
              That was the last cue. Press <span class="kbd">End run</span> to close the sheet.
            </p>

            <div :if={@ended} class="panel">
              <div class="panel__head">
                <h2 class="panel__title">Run summary</h2>
              </div>
              <div class="panel__body">
                <dl class="detail-list">
                  <.detail label="Cue sheet">{@cue_sheet.name}</.detail>
                  <.detail label="Production">{@production.title}</.detail>
                  <.detail label="Cues fired">
                    <span class="tabular">{@position}</span> of {length(@cues)}
                  </.detail>
                  <.detail label="Final cue">
                    {cue_label(List.last(@cues))}
                  </.detail>
                  <.detail label="Elapsed run time">
                    <span class="timer">{Format.elapsed(@elapsed)}</span>
                  </.detail>
                  <.detail label="Operator">{@current_user.name}</.detail>
                </dl>
                <p class="muted small">
                  This summary stays on screen only — Stagehand does not write show reports.
                </p>
              </div>
            </div>
          </div>

          <aside class="run__list" aria-label="Cue list">
            <div :for={{scene, scene_cues} <- grouped_cues(@cues)}>
              <div class="run__scene">Scene {scene.number} · {scene.title}</div>
              <div
                :for={{cue, index} <- scene_cues}
                id={"run-cue-#{index}"}
                phx-hook="ScrollToCurrent"
                data-current={to_string(index == @index)}
                class={[
                  "run__list-item",
                  index == @index && "is-current",
                  index < @index && "is-done"
                ]}
              >
                <span class="tabular table__primary">{cue.cue_number}</span>
                <.icon name={Format.cue_type_icon(cue.cue_type)} size="14" />
                <span class="muted small">{cue.description}</span>
              </div>
            </div>
          </aside>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp go(socket) do
    %{index: index, ended: ended, cues: cues, last_action_at: last} = socket.assigns
    now = System.monotonic_time(:millisecond)

    cond do
      ended or cues == [] ->
        socket

      debounced?(last, now) ->
        socket

      index < 0 ->
        assign(socket,
          index: 0,
          started_at: now,
          last_action_at: now,
          at_end: length(cues) == 1,
          elapsed: 0
        )

      index >= length(cues) - 1 ->
        assign(socket, last_action_at: now, at_end: true)

      true ->
        assign(socket,
          index: index + 1,
          last_action_at: now,
          at_end: index + 1 == length(cues) - 1,
          elapsed: elapsed_seconds(socket.assigns)
        )
    end
  end

  defp debounced?(last, now) when is_integer(last), do: now - last < @debounce_ms
  defp debounced?(_last, _now), do: false

  defp back(socket) do
    %{index: index, ended: ended} = socket.assigns

    cond do
      ended -> socket
      index <= 0 -> assign(socket, index: -1, at_end: false, elapsed: 0, started_at: nil)
      true -> assign(socket, index: index - 1, at_end: false)
    end
  end

  defp end_run(socket) do
    if socket.assigns.index < 0 do
      socket
    else
      assign(socket, ended: true, elapsed: elapsed_seconds(socket.assigns))
    end
  end

  defp restart(socket) do
    assign(socket,
      index: -1,
      started_at: nil,
      elapsed: 0,
      ended: false,
      at_end: false,
      last_action_at: nil
    )
  end

  defp elapsed_seconds(%{started_at: nil}), do: 0

  defp elapsed_seconds(%{started_at: started_at}) do
    max(div(System.monotonic_time(:millisecond) - started_at, 1_000), 0)
  end

  defp current_cue(%{cues: [], index: _}), do: nil
  defp current_cue(%{index: index}) when index < 0, do: nil
  defp current_cue(%{cues: cues, index: index}), do: Enum.at(cues, index)

  defp next_cue(%{cues: [], index: _}), do: nil
  defp next_cue(%{cues: cues, index: index}) when index < 0, do: List.first(cues)
  defp next_cue(%{cues: cues, index: index}), do: Enum.at(cues, index + 1)

  defp cue_label(nil), do: "—"
  defp cue_label(%Cue{cue_number: cue_number}), do: cue_number

  defp grouped_cues(cues) do
    cues
    |> Enum.with_index()
    |> Enum.chunk_by(fn {cue, _index} -> cue.scene_id end)
    |> Enum.map(fn chunk ->
      {first, _} = List.first(chunk)
      scene = first.scene

      {scene, chunk}
    end)
  end
end
