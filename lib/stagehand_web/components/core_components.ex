defmodule StagehandWeb.CoreComponents do
  @moduledoc """
  The shared UI vocabulary for Stagehand: a Swiss-minimal system built from the
  committed design tokens (see `assets/css/app.css`). Every component ships its
  default, hover, active, focus-visible, disabled and loading states.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.JS

  @icons %{
    "plus" => "M12 5v14M5 12h14",
    "search" => "M11 19a8 8 0 1 0 0-16 8 8 0 0 0 0 16zM21 21l-4.35-4.35",
    "pencil" => "M12 20h9M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4 12.5-12.5z",
    "trash" => "M3 6h18M8 6V4h8v2M19 6l-1 14H6L5 6M10 11v6M14 11v6",
    "chevron-left" => "M15 18l-6-6 6-6",
    "chevron-right" => "M9 18l6-6-6-6",
    "play" => "M6 3l14 9-14 9V3z",
    "back" => "M19 12H5M12 19l-7-7 7-7",
    "calendar" => "M8 2v4M16 2v4M3 10h18M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z",
    "users" => "M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8z",
    "box" => "M21 16V8l-9-5-9 5v8l9 5 9-5zM3.3 7.3L12 12l8.7-4.7M12 22V12",
    "lighting" => "M9 18h6M10 22h4M12 2v2M4.9 4.9l1.4 1.4M2 12h2M20 12h2M17.7 6.3l1.4-1.4M9 18a6 6 0 1 1 6 0v1H9v-1z",
    "sound" => "M11 5L6 9H2v6h4l5 4V5zM19.1 4.9a10 10 0 0 1 0 14.2M15.5 8.5a5 5 0 0 1 0 7",
    "x" => "M18 6L6 18M6 6l12 12",
    "logout" => "M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9",
    "filter" => "M22 3H2l8 9.46V19l4 2v-8.54L22 3z",
    "check" => "M20 6L9 17l-5-5",
    "dashboard" => "M3 3h7v7H3zM14 3h7v7h-7zM14 14h7v7h-7zM3 14h7v7H3z",
    "clock" => "M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20zM12 6v6l4 2",
    "sheet" => "M4 3h16v18H4zM4 9h16M4 15h16M9 3v18M15 3v18",
    "pin" => "M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0zM12 13a3 3 0 1 0 0-6 3 3 0 0 0 0 6z",
    "archive" => "M3 4h18v4H3zM5 8v12h14V8M10 12h4",
    "arrow-right" => "M5 12h14M12 5l7 7-7 7",
    "alert" => "M12 9v4M12 17h.01M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z",
    "info" => "M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20zM12 16v-4M12 8h.01"
  }

  @doc "Inline stroke icon from the single icon set used app-wide."
  attr :name, :string, required: true
  attr :size, :string, default: "20"
  attr :class, :string, default: nil

  def icon(assigns) do
    assigns = assign(assigns, :path, Map.fetch!(@icons, assigns.name))

    ~H"""
    <svg
      class={["icon", @class]}
      viewBox="0 0 24 24"
      width={@size}
      height={@size}
      fill="none"
      stroke="currentColor"
      stroke-width="1.6"
      stroke-linecap="round"
      stroke-linejoin="round"
      aria-hidden="true"
      focusable="false"
    >
      <path d={@path} />
    </svg>
    """
  end

  @doc "A flash message with a dismiss control."
  attr :kind, :atom, values: [:info, :error], required: true
  attr :flash, :map, required: true

  def flash(assigns) do
    assigns = assign(assigns, :message, Phoenix.Flash.get(assigns.flash, assigns.kind))

    ~H"""
    <div
      :if={@message}
      id={"flash-#{@kind}"}
      class={["alert", "alert--#{@kind}"]}
      role="status"
    >
      <.icon name={if @kind == :error, do: "alert", else: "info"} />
      <p class="alert__text">{@message}</p>
      <button
        type="button"
        class="alert__close"
        aria-label="Dismiss message"
        phx-click={JS.push("lv:clear-flash", value: %{key: to_string(@kind)}) |> JS.hide(to: "#flash-#{@kind}")}
      >
        <.icon name="x" size="16" />
      </button>
    </div>
    """
  end

  @doc "Renders the info and error flashes."
  attr :flash, :map, required: true
  attr :id, :string, default: "flash-group"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} class="flash-group" aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />
    </div>
    """
  end

  @doc """
  A button. `variant` picks the visual treatment; the loading state comes from
  `phx-disable-with`, which disables the control while the event is in flight.
  """
  attr :variant, :string, default: "primary", values: ~w(primary secondary ghost danger quiet)
  attr :type, :string, default: "button"
  attr :size, :string, default: "md", values: ~w(md sm)
  attr :rest, :global,
    include: ~w(disabled form name value phx-click phx-disable-with phx-value-id title aria-label)

  slot :inner_block, required: true

  def button(assigns) do
    ~H"""
    <button type={@type} class={["btn", "btn--#{@variant}", @size == "sm" && "btn--sm"]} {@rest}>
      {render_slot(@inner_block)}
    </button>
    """
  end

  @doc "Page heading block: eyebrow, title, optional lede and an actions slot."
  attr :eyebrow, :string, default: nil
  attr :title, :string, required: true
  attr :lede, :string, default: nil
  attr :size, :string, default: "md", values: ~w(md lg)
  slot :actions

  def page_header(assigns) do
    ~H"""
    <header class="page-head">
      <div class="page-head__text">
        <p :if={@eyebrow} class="eyebrow">{@eyebrow}</p>
        <h1 class={["page-title", @size == "lg" && "page-title--lg"]}>{@title}</h1>
        <p :if={@lede} class="lede">{@lede}</p>
      </div>
      <div :if={@actions != []} class="page-head__actions">
        {render_slot(@actions)}
      </div>
    </header>
    """
  end

  @doc "A back link to a parent screen."
  attr :to, :string, required: true
  attr :label, :string, required: true

  def back_link(assigns) do
    ~H"""
    <a class="back-link" href={@to}>
      <.icon name="back" size="16" /> {@label}
    </a>
    """
  end

  @doc """
  The signature metric: a small uppercase label chip on a 1px leader line with
  the number below it.
  """
  attr :label, :string, required: true
  attr :value, :any, required: true
  attr :hint, :string, default: nil

  def metric(assigns) do
    ~H"""
    <div class="metric">
      <span class="metric__label">{@label}</span>
      <span class="metric__value">{@value}</span>
      <span :if={@hint} class="metric__hint">{@hint}</span>
    </div>
    """
  end

  @doc "A status pill. `tone` is one of ok, warn, bad, info, muted."
  attr :tone, :string, default: "muted"
  attr :label, :string, required: true
  attr :icon_name, :string, default: nil

  def pill(assigns) do
    ~H"""
    <span class={["pill", "pill--#{@tone}"]}>
      <.icon :if={@icon_name} name={@icon_name} size="14" />
      {@label}
    </span>
    """
  end

  @doc "The designed empty state: what is missing, why, and the action to take."
  attr :title, :string, required: true
  attr :message, :string, required: true
  attr :icon_name, :string, default: "box"
  slot :action

  def empty_state(assigns) do
    ~H"""
    <div class="empty">
      <span class="empty__icon"><.icon name={@icon_name} size="22" /></span>
      <h2 class="empty__title">{@title}</h2>
      <p class="empty__message">{@message}</p>
      <div :if={@action != []} class="empty__action">{render_slot(@action)}</div>
    </div>
    """
  end

  @doc "One row of a definition list — used on detail screens."
  attr :label, :string, required: true
  slot :inner_block, required: true

  def detail(assigns) do
    ~H"""
    <div class="detail">
      <dt class="detail__label">{@label}</dt>
      <dd class="detail__value">{render_slot(@inner_block)}</dd>
    </div>
    """
  end

  @doc "Form field wrapper: label, control, hint and errors."
  attr :id, :any, default: nil
  attr :name, :any
  attr :value, :any
  attr :field, Phoenix.HTML.FormField, doc: "a form field struct from @form[:field]"
  attr :type, :string, default: "text"
  attr :label, :string, required: true
  attr :hint, :string, default: nil
  attr :prompt, :string, default: nil
  attr :options, :list, default: []
  attr :errors, :list, default: []
  attr :class, :string, default: nil

  attr :rest, :global,
    include: ~w(autocomplete placeholder min max step rows inputmode maxlength minlength required disabled)

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, Enum.map(field.errors, &translate_error/1))
    |> assign_new(:name, fn -> field.name end)
    |> assign_new(:value, fn -> field.value end)
    |> input()
  end

  def input(%{type: "select"} = assigns) do
    ~H"""
    <div class={["field", @class]}>
      <label for={@id} class="field__label">{@label}</label>
      <select id={@id} name={@name} class="select" aria-invalid={@errors != []} {@rest}>
        <option :if={@prompt} value="">{@prompt}</option>
        {Phoenix.HTML.Form.options_for_select(@options, @value)}
      </select>
      <p :if={@hint} class="field__hint">{@hint}</p>
      <p :for={msg <- @errors} class="field__error">{msg}</p>
    </div>
    """
  end

  def input(%{type: "textarea"} = assigns) do
    ~H"""
    <div class={["field", @class]}>
      <label for={@id} class="field__label">{@label}</label>
      <textarea id={@id} name={@name} class="textarea" rows="3" aria-invalid={@errors != []} {@rest}>{@value}</textarea>
      <p :if={@hint} class="field__hint">{@hint}</p>
      <p :for={msg <- @errors} class="field__error">{msg}</p>
    </div>
    """
  end

  def input(%{type: "checkbox"} = assigns) do
    ~H"""
    <div class={["field", "field--check", @class]}>
      <label class="check" for={@id}>
        <input type="hidden" name={@name} value="false" />
        <input
          type="checkbox"
          id={@id}
          name={@name}
          value="true"
          checked={@value in [true, "true"]}
          class="check__input"
          {@rest}
        />
        <span>{@label}</span>
      </label>
      <p :if={@hint} class="field__hint">{@hint}</p>
      <p :for={msg <- @errors} class="field__error">{msg}</p>
    </div>
    """
  end

  def input(assigns) do
    ~H"""
    <div class={["field", @class]}>
      <label for={@id} class="field__label">{@label}</label>
      <input
        type={@type}
        id={@id}
        name={@name}
        value={@value}
        class="input"
        aria-invalid={@errors != []}
        {@rest}
      />
      <p :if={@hint} class="field__hint">{@hint}</p>
      <p :for={msg <- @errors} class="field__error">{msg}</p>
    </div>
    """
  end

  @doc "Renders the errors of a form field without the control (inline detail screens)."
  attr :field, Phoenix.HTML.FormField, doc: "a form field struct from @form[:field]"

  def field_errors(assigns) do
    assigns = assign(assigns, :errors, Enum.map(assigns.field.errors, &translate_error/1))

    ~H"""
    <p :for={msg <- @errors} class="field__error">{msg}</p>
    """
  end

  @doc """
  Renders a form's non-field errors, so a failed submit is never silent.
  """
  attr :form, Phoenix.HTML.Form, doc: "the form to report errors for"

  def form_errors(assigns) do
    ~H"""
    <div :if={@form.errors != []} class="alert alert--error" role="alert">
      <.icon name="alert" />
      <p class="alert__text">
        Please fix the highlighted {if length(@form.errors) == 1, do: "field", else: "fields"} and try again.
      </p>
    </div>
    """
  end

  defp translate_error({message, opts}) when is_binary(message) do
    Enum.reduce(opts, message, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", to_string(value))
    end)
  end

  defp translate_error(message) when is_binary(message), do: message
end
