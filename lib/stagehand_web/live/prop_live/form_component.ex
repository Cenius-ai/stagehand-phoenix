defmodule StagehandWeb.PropLive.FormComponent do
  @moduledoc "The prop form, shared by the create and edit screens."

  use StagehandWeb, :html

  alias Stagehand.Props.Prop

  attr :form, Phoenix.HTML.Form, required: true
  attr :cancel_to, :string, required: true
  attr :submit_label, :string, required: true

  def prop_form(assigns) do
    ~H"""
    <.form for={@form} id="prop-form" phx-change="validate" phx-submit="save" class="stack">
      <.form_errors form={@form} />

      <div class="form-grid form-grid--two">
        <.input
          field={@form[:name]}
          type="text"
          label="Prop name"
          placeholder="Brass hand bell"
          maxlength="120"
          autocomplete="off"
        />
        <.input
          field={@form[:category]}
          type="select"
          label="Category"
          options={Prop.category_options()}
        />
        <.input field={@form[:status]} type="select" label="Status" options={Prop.status_options()} />
        <.input
          field={@form[:location]}
          type="text"
          label="Location"
          placeholder="Prop table, stage left"
          maxlength="120"
          autocomplete="off"
        />
        <.input
          field={@form[:quantity]}
          type="number"
          label="Quantity"
          min="1"
          max="999"
          step="1"
          inputmode="numeric"
        />
        <.input
          field={@form[:notes]}
          type="textarea"
          label="Notes"
          class="field--wide"
          rows="3"
          maxlength="1000"
          placeholder="Who carries it, when it is used, anything the crew should know."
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
