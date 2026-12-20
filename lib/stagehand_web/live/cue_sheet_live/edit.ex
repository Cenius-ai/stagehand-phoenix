defmodule StagehandWeb.CueSheetLive.Edit do
  @moduledoc """
  The cue sheet editor: scenes in running order, each with its lighting and sound
  cues. Adding, editing and deleting happens inline and persists immediately.
  """

  use StagehandWeb, :live_view

  alias Stagehand.{CueSheets, Productions}
  alias Stagehand.CueSheets.{Cue, Scene}

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case CueSheets.get_cue_sheet_with_scenes(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "That cue sheet no longer exists.")
         |> push_navigate(to: "/productions")}

      cue_sheet ->
        production = Productions.get_production!(cue_sheet.production_id)

        {:ok,
         socket
         |> assign(
           page_title: cue_sheet.name,
           cue_sheet: cue_sheet,
           production: production,
           scene_edit_id: nil,
           cue_edit_id: nil,
           add_cue_scene_id: nil,
           editing_sheet: false
         )
         |> assign_forms()}
    end
  end

  @impl true
  def handle_event("add_scene", %{"scene" => params}, socket) do
    case CueSheets.create_scene(socket.assigns.cue_sheet.id, params) do
      {:ok, scene} ->
        {:noreply,
         socket
         |> put_flash(:info, "Scene #{scene.number} added.")
         |> reload()}

      {:error, changeset} ->
        {:noreply, assign(socket, new_scene_form: to_form(changeset, as: :scene))}
    end
  end

  def handle_event("start_scene_edit", %{"id" => id}, socket) do
    case CueSheets.get_scene(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That scene no longer exists.")}

      scene ->
        {:noreply,
         assign(socket,
           scene_edit_id: id,
           scene_edit_form: to_form(CueSheets.change_scene(scene), as: :scene_edit)
         )}
    end
  end

  def handle_event("cancel_scene_edit", _params, socket) do
    {:noreply, assign(socket, scene_edit_id: nil)}
  end

  def handle_event("update_scene", %{"scene_id" => id, "scene_edit" => params}, socket) do
    case CueSheets.get_scene(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That scene no longer exists.")}

      scene ->
        case CueSheets.update_scene(scene, params) do
          {:ok, updated} ->
            {:noreply,
             socket
             |> put_flash(:info, "Scene #{updated.number} updated.")
             |> assign(scene_edit_id: nil)
             |> reload()}

          {:error, changeset} ->
            {:noreply,
             assign(socket,
               scene_edit_id: id,
               scene_edit_form: to_form(changeset, as: :scene_edit)
             )}
        end
    end
  end

  def handle_event("delete_scene", %{"id" => id}, socket) do
    case CueSheets.get_scene(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That scene no longer exists.")}

      scene ->
        {:ok, deleted} = CueSheets.delete_scene(scene)

        {:noreply,
         socket
         |> put_flash(:info, "Scene #{deleted.number} deleted with its cues.")
         |> reload()}
    end
  end

  def handle_event("toggle_add_cue", %{"id" => id}, socket) do
    next = if socket.assigns.add_cue_scene_id == id, do: nil, else: id

    {:noreply,
     socket
     |> assign(add_cue_scene_id: next, cue_edit_id: nil)
     |> assign(new_cue_form: new_cue_form())}
  end

  def handle_event("add_cue", %{"scene_id" => scene_id, "cue" => params}, socket) do
    case CueSheets.create_cue(scene_id, params) do
      {:ok, cue} ->
        {:noreply,
         socket
         |> put_flash(:info, "Cue #{cue.cue_number} added.")
         |> assign(add_cue_scene_id: scene_id)
         |> reload()}

      {:error, changeset} ->
        {:noreply,
         socket
         |> assign(add_cue_scene_id: scene_id, new_cue_form: to_form(changeset, as: :cue))}
    end
  end

  def handle_event("start_cue_edit", %{"id" => id}, socket) do
    case CueSheets.get_cue(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That cue no longer exists.")}

      cue ->
        {:noreply,
         assign(socket,
           cue_edit_id: id,
           add_cue_scene_id: nil,
           cue_edit_form: to_form(CueSheets.change_cue(cue), as: :cue_edit)
         )}
    end
  end

  def handle_event("cancel_cue_edit", _params, socket) do
    {:noreply, assign(socket, cue_edit_id: nil)}
  end

  def handle_event("update_cue", %{"cue_id" => id, "cue_edit" => params}, socket) do
    case CueSheets.get_cue(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That cue no longer exists.")}

      cue ->
        case CueSheets.update_cue(cue, params) do
          {:ok, updated} ->
            {:noreply,
             socket
             |> put_flash(:info, "Cue #{updated.cue_number} updated.")
             |> assign(cue_edit_id: nil)
             |> reload()}

          {:error, changeset} ->
            {:noreply,
             assign(socket, cue_edit_id: id, cue_edit_form: to_form(changeset, as: :cue_edit))}
        end
    end
  end

  def handle_event("delete_cue", %{"id" => id}, socket) do
    case CueSheets.get_cue(id) do
      nil ->
        {:noreply, put_flash(socket, :error, "That cue no longer exists.")}

      cue ->
        {:ok, deleted} = CueSheets.delete_cue(cue)

        {:noreply,
         socket
         |> put_flash(:info, "Cue #{deleted.cue_number} deleted.")
         |> reload()}
    end
  end

  def handle_event("start_sheet_edit", _params, socket) do
    {:noreply,
     assign(socket,
       editing_sheet: true,
       sheet_form: to_form(CueSheets.change_cue_sheet(socket.assigns.cue_sheet), as: :cue_sheet)
     )}
  end

  def handle_event("cancel_sheet_edit", _params, socket) do
    {:noreply, assign(socket, editing_sheet: false)}
  end

  def handle_event("update_sheet", %{"cue_sheet" => params}, socket) do
    case CueSheets.update_cue_sheet(socket.assigns.cue_sheet, params) do
      {:ok, cue_sheet} ->
        socket =
          socket
          |> put_flash(:info, "Cue sheet updated.")
          |> assign(editing_sheet: false, cue_sheet: cue_sheet)

        {:noreply, reload(socket)}

      {:error, changeset} ->
        {:noreply,
         assign(socket, editing_sheet: true, sheet_form: to_form(changeset, as: :cue_sheet))}
    end
  end

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :stats, cue_stats(assigns.cue_sheet))

    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user} active={:productions}>
      <:subnav>
        <Layouts.workspace_nav production={@production} active={:cue_sheets} />
        <Layouts.cue_sheet_nav cue_sheet={@cue_sheet} production={@production} active={:edit} />
      </:subnav>

      <.back_link to={~p"/productions/#{@production.id}/cue-sheets"} label="Cue sheets" />

      <.page_header eyebrow={@production.title} title={@cue_sheet.name} size="lg">
        <:actions>
          <.pill tone="info" label={Format.count_label(@stats.total, "cue")} />
          <a class="btn btn--primary" href={~p"/cue-sheets/#{@cue_sheet.id}/run"}>
            <.icon name="play" size="16" /> Run this sheet
          </a>
          <button type="button" class="btn btn--secondary" phx-click="start_sheet_edit">
            <.icon name="pencil" size="16" /> Edit details
          </button>
        </:actions>
      </.page_header>

      <div class="grid-metrics">
        <.metric label="Scenes" value={@stats.scenes} />
        <.metric label="Lighting cues" value={@stats.lighting} />
        <.metric label="Sound cues" value={@stats.sound} />
        <.metric label="Total cues" value={@stats.total} />
      </div>

      <section :if={@editing_sheet} class="section panel">
        <div class="panel__head"><h2 class="panel__title">Cue sheet details</h2></div>
        <div class="panel__body">
          <.form for={@sheet_form} id="cue-sheet-details" phx-submit="update_sheet" class="stack">
            <.form_errors form={@sheet_form} />
            <.input field={@sheet_form[:name]} type="text" label="Name" maxlength="120" />
            <.input field={@sheet_form[:description]} type="textarea" label="Description" rows="3" />
            <div class="form-actions">
              <.button type="submit" variant="primary" phx-disable-with="Saving…">Save details</.button>
              <button type="button" class="btn btn--secondary" phx-click="cancel_sheet_edit">Cancel</button>
            </div>
          </.form>
        </div>
      </section>

      <section class="section panel">
        <div class="panel__head">
          <h2 class="panel__title">Add a scene</h2>
          <span class="muted small">Scenes run top to bottom, cues in the order you add them.</span>
        </div>
        <div class="panel__body">
          <.form for={@new_scene_form} id="new-scene-form" phx-submit="add_scene" class="stack">
            <.form_errors form={@new_scene_form} />
            <div class="form-grid form-grid--two">
              <.input
                field={@new_scene_form[:number]}
                type="text"
                label="Scene number"
                placeholder="1"
                maxlength="20"
              />
              <.input
                field={@new_scene_form[:title]}
                type="text"
                label="Scene title"
                placeholder="The wood near Athens"
                maxlength="120"
              />
            </div>
            <div class="form-actions">
              <.button type="submit" variant="primary" phx-disable-with="Adding…">
                <.icon name="plus" size="16" /> Add scene
              </.button>
            </div>
          </.form>
        </div>
      </section>

      <div :if={@cue_sheet.scenes == []} class="section">
        <.empty_state
          icon_name="sheet"
          title="This cue sheet has no scenes yet"
          message="Add the first scene above — for example “1 · The wood near Athens” — then add its lighting and sound cues."
        />
      </div>

      <section :for={scene <- @cue_sheet.scenes} class="section panel">
        <div class="panel__head">
          <h2 class="panel__title">
            <span class="tabular">Scene {scene.number}</span> · {scene.title}
          </h2>
          <div class="cluster">
            <span class="muted small">{Format.count_label(length(scene.cues), "cue")}</span>
            <button
              type="button"
              class="btn btn--ghost btn--sm"
              phx-click="start_scene_edit"
              phx-value-id={scene.id}
            >
              <.icon name="pencil" size="14" /> Edit scene
            </button>
            <button
              type="button"
              class="btn btn--ghost btn--sm"
              phx-click="delete_scene"
              phx-value-id={scene.id}
              data-confirm={"Delete scene #{scene.number} and its cues?"}
            >
              <.icon name="trash" size="14" /> Delete
            </button>
            <button
              type="button"
              class="btn btn--secondary btn--sm"
              phx-click="toggle_add_cue"
              phx-value-id={scene.id}
            >
              <.icon name="plus" size="14" /> Add cue
            </button>
          </div>
        </div>

        <div :if={@scene_edit_id == scene.id} class="panel__body">
          <.form
            for={@scene_edit_form}
            id={"edit-scene-#{scene.id}"}
            phx-submit="update_scene"
            class="stack"
          >
            <input type="hidden" name="scene_id" value={scene.id} />
            <.form_errors form={@scene_edit_form} />
            <div class="form-grid form-grid--two">
              <.input field={@scene_edit_form[:number]} type="text" label="Scene number" maxlength="20" />
              <.input field={@scene_edit_form[:title]} type="text" label="Scene title" maxlength="120" />
            </div>
            <div class="form-actions">
              <.button type="submit" variant="primary" phx-disable-with="Saving…">Save scene</.button>
              <button type="button" class="btn btn--secondary" phx-click="cancel_scene_edit">Cancel</button>
            </div>
          </.form>
        </div>

        <div :if={scene.cues == []} class="panel__body muted small">
          No cues in this scene yet. Use “Add cue” to write the first lighting or sound cue.
        </div>

        <div :if={scene.cues != []} class="panel__body panel__body--flush">
          <div class="table-wrap">
            <table class="table table--stack">
              <thead>
                <tr>
                  <th scope="col">Cue</th>
                  <th scope="col">Type</th>
                  <th scope="col">Description</th>
                  <th scope="col">Standby</th>
                  <th scope="col"><span class="sr-only">Actions</span></th>
                </tr>
              </thead>
              <tbody>
                <tr :for={cue <- scene.cues}>
                  <td data-label="Cue" class="tabular table__primary">{cue.cue_number}</td>
                  <td data-label="Type">
                    <.pill
                      tone={Format.cue_tone(cue.cue_type)}
                      label={Cue.type_label(cue.cue_type)}
                      icon_name={Format.cue_type_icon(cue.cue_type)}
                    />
                  </td>
                  <td data-label="Description">{cue.description}</td>
                  <td data-label="Standby" class="muted">{cue.standby_text || "—"}</td>
                  <td>
                    <div class="row-actions">
                      <button
                        type="button"
                        class="btn btn--ghost btn--sm"
                        phx-click="start_cue_edit"
                        phx-value-id={cue.id}
                      >
                        Edit
                      </button>
                      <button
                        type="button"
                        class="btn btn--ghost btn--sm"
                        phx-click="delete_cue"
                        phx-value-id={cue.id}
                        data-confirm={"Delete cue #{cue.cue_number}?"}
                        aria-label={"Delete cue #{cue.cue_number}"}
                      >
                        <.icon name="trash" size="14" />
                      </button>
                    </div>
                  </td>
                </tr>
                <tr :if={@cue_edit_id && Enum.any?(scene.cues, &(&1.id == @cue_edit_id))}>
                  <td colspan="5">
                    <.form
                      for={@cue_edit_form}
                      id={"edit-cue-#{@cue_edit_id}"}
                      phx-submit="update_cue"
                      class="stack"
                    >
                      <input type="hidden" name="cue_id" value={@cue_edit_id} />
                      <.form_errors form={@cue_edit_form} />
                      <div class="form-grid form-grid--two">
                        <.input
                          field={@cue_edit_form[:cue_number]}
                          type="text"
                          label="Cue number"
                          maxlength="20"
                        />
                        <.input
                          field={@cue_edit_form[:cue_type]}
                          type="select"
                          label="Cue type"
                          options={Cue.type_options()}
                        />
                        <.input
                          field={@cue_edit_form[:description]}
                          type="text"
                          label="Description"
                          maxlength="500"
                          class="field--wide"
                        />
                        <.input
                          field={@cue_edit_form[:standby_text]}
                          type="text"
                          label="Standby"
                          maxlength="300"
                          class="field--wide"
                        />
                      </div>
                      <div class="form-actions">
                        <.button type="submit" variant="primary" phx-disable-with="Saving…">
                          Save cue
                        </.button>
                        <button type="button" class="btn btn--secondary" phx-click="cancel_cue_edit">
                          Cancel
                        </button>
                      </div>
                    </.form>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>

        <div :if={@add_cue_scene_id == scene.id} class="panel__body">
          <.form for={@new_cue_form} id={"new-cue-#{scene.id}"} phx-submit="add_cue" class="stack">
            <input type="hidden" name="scene_id" value={scene.id} />
            <.form_errors form={@new_cue_form} />
            <div class="form-grid form-grid--two">
              <.input
                field={@new_cue_form[:cue_number]}
                type="text"
                label="Cue number"
                placeholder="LX 12"
                maxlength="20"
              />
              <.input
                field={@new_cue_form[:cue_type]}
                type="select"
                label="Cue type"
                options={Cue.type_options()}
              />
              <.input
                field={@new_cue_form[:description]}
                type="text"
                label="Description"
                placeholder="Babies' eyes down to 40%"
                maxlength="500"
                class="field--wide"
              />
              <.input
                field={@new_cue_form[:standby_text]}
                type="text"
                label="Standby text"
                placeholder="Standby LX 12 on the fairy entrance."
                maxlength="300"
                class="field--wide"
              />
            </div>
            <div class="form-actions">
              <.button type="submit" variant="primary" phx-disable-with="Adding…">
                Add cue to scene {scene.number}
              </.button>
              <button type="button" class="btn btn--secondary" phx-click="toggle_add_cue" phx-value-id={scene.id}>
                Cancel
              </button>
            </div>
          </.form>
        </div>
      </section>
    </Layouts.app>
    """
  end

  defp reload(socket) do
    cue_sheet = CueSheets.get_cue_sheet_with_scenes(socket.assigns.cue_sheet.id)

    socket
    |> assign(cue_sheet: cue_sheet)
    |> assign_forms()
  end

  defp assign_forms(socket) do
    assign(socket,
      new_scene_form: to_form(CueSheets.change_scene(%Scene{cue_sheet_id: socket.assigns.cue_sheet.id}), as: :scene),
      new_cue_form: new_cue_form(),
      scene_edit_form:
        socket.assigns[:scene_edit_form] ||
          to_form(CueSheets.change_scene(%Scene{}), as: :scene_edit),
      cue_edit_form:
        socket.assigns[:cue_edit_form] || to_form(CueSheets.change_cue(%Cue{}), as: :cue_edit),
      sheet_form: to_form(CueSheets.change_cue_sheet(socket.assigns.cue_sheet), as: :cue_sheet)
    )
  end

  defp new_cue_form do
    to_form(CueSheets.change_cue(%Cue{}), as: :cue)
  end

  defp cue_stats(cue_sheet) do
    cues = Enum.flat_map(cue_sheet.scenes, & &1.cues)

    %{
      scenes: length(cue_sheet.scenes),
      lighting: Enum.count(cues, &(&1.cue_type == "lighting")),
      sound: Enum.count(cues, &(&1.cue_type == "sound")),
      total: length(cues)
    }
  end
end
