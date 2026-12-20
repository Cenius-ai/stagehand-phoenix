defmodule StagehandWeb.Layouts do
  @moduledoc """
  The application shell: a 56px top bar with inline primary navigation, a sticky
  tinted sub-bar carrying workspace navigation and per-screen filters, and a
  full-width content canvas.
  """

  use StagehandWeb, :html

  @doc """
  The document skeleton. Everything is served from this origin — no CDN, no
  remote fonts, no inline script (the CSP is `script-src 'self'`).
  """
  attr :page_title, :string, default: "Stagehand"
  slot :inner_block, required: true

  def root(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta name="csrf-token" content={get_csrf_token()} />
        <title>{@page_title} · Stagehand</title>
        <meta
          name="description"
          content="Stagehand — prop inventory, cue sheets and rehearsal call times for theatre production teams."
        />
        <link rel="icon" href="/favicon.ico" />
        <link rel="stylesheet" href="/assets/app.css" />
        <script defer src="/assets/vendor/phoenix.min.js"></script>
        <script defer src="/assets/vendor/phoenix_live_view.min.js"></script>
        <script defer src="/assets/app.js"></script>
      </head>
      <body>
        {@inner_content}
      </body>
    </html>
    """
  end

  @doc "Signed-in application shell."
  attr :flash, :map, required: true
  attr :current_user, :map, required: true
  attr :active, :atom, default: nil
  slot :subnav
  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <header class="topbar">
      <div class="topbar__inner">
        <a class="brand" href="/dashboard" aria-label="Stagehand home">
          <span class="brand__mark" aria-hidden="true"></span>
          <span class="brand__name">Stagehand</span>
        </a>

        <nav class="topnav" aria-label="Primary">
          <a class={["topnav__link", @active == :dashboard && "is-active"]} href="/dashboard">Dashboard</a>
          <a class={["topnav__link", @active == :productions && "is-active"]} href="/productions">
            Productions
          </a>
          <a class={["topnav__link", @active == :my_calls && "is-active"]} href="/my/calls">
            My calls
          </a>
        </nav>

        <div class="topbar__user">
          <span class="user-chip">
            <span class="user-chip__name">{@current_user.name}</span>
            <span class="user-chip__role">{@current_user.role}</span>
          </span>
          <form action={~p"/sign-out"} method="post">
            <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
            <input type="hidden" name="_method" value="delete" />
            <button type="submit" class="btn btn--quiet btn--sm">
              <.icon name="logout" size="16" /> Sign out
            </button>
          </form>
        </div>
      </div>
    </header>

    <div :if={@subnav != []} class="subbar">
      <div class="subbar__inner">{render_slot(@subnav)}</div>
    </div>

    <main class="canvas" id="content">
      {render_slot(@inner_block)}
    </main>

    <.flash_group flash={@flash} />
    """
  end

  @doc "Public shell used by the landing page, sign-in and sign-up."
  attr :flash, :map, required: true
  attr :current_user, :map, default: nil
  slot :inner_block, required: true

  def public(assigns) do
    ~H"""
    <header class="topbar topbar--public">
      <div class="topbar__inner">
        <a class="brand" href="/" aria-label="Stagehand home">
          <span class="brand__mark" aria-hidden="true"></span>
          <span class="brand__name">Stagehand</span>
        </a>
        <div class="topbar__user">
          <a :if={@current_user} class="btn btn--secondary btn--sm" href="/dashboard">
            Back to dashboard
          </a>
          <a :if={is_nil(@current_user)} class="btn btn--quiet btn--sm" href="/sign-up">
            Create account
          </a>
        </div>
      </div>
    </header>

    <main class="canvas canvas--plain" id="content">
      {render_slot(@inner_block)}
    </main>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Workspace navigation for everything scoped to one production. Cast members only
  get the overview: the other sections are stage-management screens, and linking
  them to a redirect would be a dead end.
  """
  attr :production, :map, required: true
  attr :active, :atom, required: true
  attr :admin, :boolean, default: true

  def workspace_nav(assigns) do
    ~H"""
    <nav class="wsnav" aria-label="Production sections">
      <a class={["wsnav__link", @active == :overview && "is-active"]} href={"/productions/#{@production.id}"}>
        Overview
      </a>
      <a
        :if={@admin}
        class={["wsnav__link", @active == :props && "is-active"]}
        href={"/productions/#{@production.id}/props"}
      >
        Props
      </a>
      <a
        :if={@admin}
        class={["wsnav__link", @active == :cue_sheets && "is-active"]}
        href={"/productions/#{@production.id}/cue-sheets"}
      >
        Cue sheets
      </a>
      <a
        :if={@admin}
        class={["wsnav__link", @active == :rehearsals && "is-active"]}
        href={"/productions/#{@production.id}/rehearsals"}
      >
        Rehearsals
      </a>
      <a
        :if={@admin}
        class={["wsnav__link", @active == :cast && "is-active"]}
        href={"/productions/#{@production.id}/cast"}
      >
        Cast
      </a>
    </nav>
    """
  end

  @doc "Department tabs for the cue sheet editor and run mode."
  attr :cue_sheet, :map, required: true
  attr :production, :map, required: true
  attr :active, :atom, required: true

  def cue_sheet_nav(assigns) do
    ~H"""
    <nav class="wsnav" aria-label="Cue sheet sections">
      <a
        class={["wsnav__link", @active == :edit && "is-active"]}
        href={"/cue-sheets/#{@cue_sheet.id}"}
      >
        Cues
      </a>
      <a class={["wsnav__link", @active == :run && "is-active"]} href={"/cue-sheets/#{@cue_sheet.id}/run"}>
        Run
      </a>
    </nav>
    """
  end
end
