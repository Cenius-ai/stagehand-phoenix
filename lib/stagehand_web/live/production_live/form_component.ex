defmodule StagehandWeb.ProductionLive.FormComponent do
  @moduledoc "The production form, shared by the create and edit screens."

  use StagehandWeb, :html

  alias Stagehand.Productions.Production

  attr :form, Phoenix.HTML.Form, required: true
  attr :cancel_to, :string, required: true
  attr :submit_label, :string, required: true

  def production_form(assigns) do
    ~H"""
    <.form for={@form} id="production-form" phx-change="validate" phx-submit="save" class="stack">
      <.form_errors form={@form} />

      <div class="form-grid form-grid--two">
        <.input
          field={@form[:title]}
          type="text"
          label="Production title"
          placeholder="A Midsummer Night's Dream"
          maxlength="120"
          autocomplete="off"
        />
        <.input
          field={@form[:playwright]}
          type="text"
          label="Playwright"
          placeholder="William Shakespeare"
          maxlength="120"
          autocomplete="off"
        />
        <.input
          field={@form[:venue]}
          type="text"
          label="Venue"
          placeholder="The Lantern Theatre, Studio 2"
          maxlength="120"
          autocomplete="off"
        />
        <.input
          field={@form[:status]}
          type="select"
          label="Status"
          options={Production.status_options()}
        />
        <.input field={@form[:start_date]} type="date" label="Opening night" />
        <.input
          field={@form[:end_date]}
          type="date"
          label="Closing night"
          hint="On or after the opening night."
        />
        <.input
          field={@form[:description]}
          type="textarea"
          label="Production notes"
          class="field--wide"
          rows="4"
          maxlength="1000"
          placeholder="Rehearsal room, notes for the company, anything the team should know."
        />
      </div>

      <div class="form-actions">
        <.button type="submit" variant="primary" phx-disable-with="Saving…">
          {@submit_label}
        </.button>
        <a class="btn btn--secondary" href={@cancel_to}>Cancel</a>
      </div>
    </.form>
    """
  end
end
