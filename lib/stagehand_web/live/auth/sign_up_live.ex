defmodule StagehandWeb.Auth.SignUpLive do
  @moduledoc """
  Self-registration. New accounts are cast accounts — stage management access is
  granted by seeding or by an administrator, never by the sign-up form.
  """

  use StagehandWeb, :live_view

  alias Stagehand.Accounts

  @impl true
  def mount(_params, _session, socket) do
    if socket.assigns[:current_user] do
      {:ok, push_navigate(socket, to: "/dashboard")}
    else
      {:ok,
       assign(socket,
         page_title: "Create account",
         show_password: false,
         errors: %{},
         form: registration_form(%{"name" => "", "email" => "", "password" => ""})
       )}
    end
  end

  @impl true
  def handle_event("validate", %{"user" => params}, socket) do
    {:noreply, assign(socket, form: registration_form(params), errors: validation_errors(params))}
  end

  def handle_event("toggle_password", _params, socket) do
    {:noreply, update(socket, :show_password, &(!&1))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.public flash={@flash} current_user={@current_user}>
      <div class="auth-grid">
        <.form
          for={@form}
          id="sign-up-form"
          action={~p"/sign-up"}
          method="post"
          phx-change="validate"
          class="auth-card"
        >
          <div>
            <p class="eyebrow">Stagehand</p>
            <h1 class="page-title page-title--lg">Create your account</h1>
            <p class="muted small">
              Cast accounts can browse productions and see their own call times. Ask your stage
              manager for full access.
            </p>
          </div>

          <div class="field">
            <label class="field__label" for="sign-up-name">Full name</label>
            <input
              type="text"
              id="sign-up-name"
              name="user[name]"
              value={@form[:name].value}
              class="input"
              autocomplete="name"
              placeholder="Nadia Okonkwo"
              required
              minlength="2"
              maxlength="80"
              phx-debounce="200"
              aria-invalid={@errors[:name] != nil}
            />
            <p :if={@errors[:name]} class="field__error">{@errors[:name]}</p>
          </div>

          <div class="field">
            <label class="field__label" for="sign-up-email">Email</label>
            <input
              type="email"
              id="sign-up-email"
              name="user[email]"
              value={@form[:email].value}
              class="input"
              autocomplete="username"
              inputmode="email"
              placeholder="you@company.com"
              required
              phx-debounce="200"
              aria-invalid={@errors[:email] != nil}
            />
            <p :if={@errors[:email]} class="field__error">{@errors[:email]}</p>
          </div>

          <div class="field">
            <label class="field__label" for="sign-up-password">Password</label>
            <div class="password-row">
              <input
                type={if @show_password, do: "text", else: "password"}
                id="sign-up-password"
                name="user[password]"
                value={@form[:password].value}
                class="input"
                autocomplete="new-password"
                required
                minlength="6"
                phx-debounce="200"
                aria-invalid={@errors[:password] != nil}
              />
              <button
                type="button"
                class="btn btn--ghost btn--sm"
                phx-click="toggle_password"
                aria-pressed={to_string(@show_password)}
              >
                {if @show_password, do: "Hide", else: "Show"}
              </button>
            </div>
            <p class="field__hint">At least 6 characters.</p>
            <p :if={@errors[:password]} class="field__error">{@errors[:password]}</p>
          </div>

          <button type="submit" id="sign-up-submit" class="btn btn--primary">
            Create account
          </button>

          <div class="form-footer">
            <span>
              Already have an account?
              <a class="link-accent" href="/sign-in">Sign in</a>
            </span>
          </div>
        </.form>

        <aside class="panel">
          <div class="panel__head"><h2 class="panel__title">What you get</h2></div>
          <div class="panel__body stack small">
            <p><strong>Productions</strong> — one workspace per show, with dates and venue.</p>
            <p><strong>Props</strong> — status, location, quantity and check-outs.</p>
            <p><strong>Cue sheets</strong> — scenes, lighting and sound cues, live run mode.</p>
            <p><strong>Calls</strong> — rehearsals with a call time for every cast member.</p>
          </div>
        </aside>
      </div>
    </Layouts.public>
    """
  end

  defp registration_form(params) do
    to_form(
      %{
        "name" => Map.get(params, "name", ""),
        "email" => Map.get(params, "email", ""),
        "password" => Map.get(params, "password", "")
      },
      as: :user
    )
  end

  defp validation_errors(params) do
    name = params |> Map.get("name", "") |> to_string() |> String.trim()
    email = params |> Map.get("email", "") |> to_string() |> String.trim()
    password = params |> Map.get("password", "") |> to_string()

    %{}
    |> add_error(:name, String.length(name) < 2, "Enter the name your stage manager will call.")
    |> add_error(:email, email == "", "Enter your email address.")
    |> add_error(
      :email,
      email != "" and not Regex.match?(~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/, email),
      "That does not look like an email address."
    )
    |> add_error(
      :email,
      email != "" and Accounts.get_user_by_email(email) != nil,
      "An account already exists for that email."
    )
    |> add_error(:password, String.length(password) < 6, "Passwords are at least 6 characters.")
  end

  defp add_error(errors, _field, false, _message), do: errors
  defp add_error(errors, field, true, message), do: Map.put_new(errors, field, message)
end
