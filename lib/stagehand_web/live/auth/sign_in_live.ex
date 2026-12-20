defmodule StagehandWeb.Auth.SignInLive do
  @moduledoc """
  Sign-in screen. The form validates live (so per-field messages appear before
  submit) and performs a regular POST to `StagehandWeb.SessionController`, which
  is the only place that can write the session cookie.
  """

  use StagehandWeb, :live_view

  @impl true
  def mount(params, _session, socket) do
    if socket.assigns[:current_user] do
      {:ok, push_navigate(socket, to: "/dashboard")}
    else
      return_to = safe_return_to(params["return_to"])

      {:ok,
       assign(socket,
         page_title: "Sign in",
         demo: Application.get_env(:stagehand, :demo_account, %{}),
         show_password: false,
         errors: %{},
         form: credentials_form(%{"email" => "", "password" => "", "return_to" => return_to})
       )}
    end
  end

  @impl true
  def handle_event("validate", %{"user" => params}, socket) do
    {:noreply, assign(socket, form: credentials_form(params), errors: validation_errors(params))}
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
          id="sign-in-form"
          action={~p"/sign-in"}
          method="post"
          phx-change="validate"
          class="auth-card"
        >
          <div>
            <p class="eyebrow">Stagehand</p>
            <h1 class="page-title page-title--lg">Sign in</h1>
            <p class="muted small">
              Stage management accounts run productions. Cast accounts see their own call times.
            </p>
          </div>

          <div class="field">
            <label class="field__label" for="sign-in-email">Email</label>
            <input
              type="email"
              id="sign-in-email"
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
            <label class="field__label" for="sign-in-password">Password</label>
            <div class="password-row">
              <input
                type={if @show_password, do: "text", else: "password"}
                id="sign-in-password"
                name="user[password]"
                value={@form[:password].value}
                class="input"
                autocomplete="current-password"
                required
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
            <p :if={@errors[:password]} class="field__error">{@errors[:password]}</p>
          </div>

          <input type="hidden" name="user[return_to]" value={@form[:return_to].value} />

          <button type="submit" id="sign-in-submit" class="btn btn--primary">
            Sign in
          </button>

          <div class="form-footer">
            <span>
              No account?
              <a class="link-accent" href="/sign-up">Create one</a>
            </span>
            <a class="link-accent" href="/">Back to overview</a>
          </div>
        </.form>

        <aside class="stack">
          <div class="demo-hint">
            <span class="eyebrow">Demo account</span>
            <code>Demo: {demo_line(@demo)}</code>
            <span class="muted small">
              Pre-loaded with a production, prop inventory, a cue sheet and rehearsal calls.
            </span>
            <form action={~p"/sign-in"} method="post">
              <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
              <input type="hidden" name="demo" value="admin" />
              <button type="submit" class="btn btn--secondary btn--sm">Sign in as demo stage manager</button>
            </form>
          </div>
          <div class="panel">
            <div class="panel__head"><h2 class="panel__title">Cast demo account</h2></div>
            <div class="panel__body small muted">
              <p>
                Cast members sign in with their own email and see only their own call times.
                The seeded cast account is <code>nadia@stagehand.dev / stagehand</code>.
              </p>
            </div>
          </div>
        </aside>
      </div>
    </Layouts.public>
    """
  end

  defp demo_line(demo) do
    "#{Map.get(demo, :email, "cenius@cenius.ai")} / #{Map.get(demo, :password, "cenius")}"
  end

  defp credentials_form(params) do
    to_form(
      %{
        "email" => Map.get(params, "email", ""),
        "password" => Map.get(params, "password", ""),
        "return_to" => Map.get(params, "return_to", "")
      },
      as: :user
    )
  end

  defp validation_errors(params) do
    email = params |> Map.get("email", "") |> to_string() |> String.trim()
    password = params |> Map.get("password", "") |> to_string()

    %{}
    |> add_error(:email, email == "", "Enter the email you use for Stagehand.")
    |> add_error(
      :email,
      email != "" and not valid_email?(email),
      "That does not look like an email address."
    )
    |> add_error(:password, password == "", "Enter your password.")
  end

  defp add_error(errors, _field, false, _message), do: errors
  defp add_error(errors, field, true, message), do: Map.put_new(errors, field, message)

  defp valid_email?(email), do: Regex.match?(~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/, email)

  defp safe_return_to(path) when is_binary(path) do
    if String.starts_with?(path, "/") and not String.starts_with?(path, "//"), do: path, else: nil
  end

  defp safe_return_to(_), do: nil
end
