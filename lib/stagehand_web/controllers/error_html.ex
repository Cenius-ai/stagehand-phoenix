defmodule StagehandWeb.ErrorHTML do
  @moduledoc """
  Rendered for plain-HTTP errors (missing routes, failed requests). LiveView
  errors are rendered by the LiveView itself.
  """

  use StagehandWeb, :html

  def render("404.html", assigns) do
    error_page(assigns, 404, "That page is not on the call sheet.", "We could not find the page you asked for.")
  end

  def render("500.html", assigns) do
    error_page(assigns, 500, "Something went wrong backstage.", "The page could not be loaded. Your data is safe — try again.")
  end

  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end

  defp error_page(assigns, status, heading, message) do
    assigns = assign(assigns, status: status, heading: heading, message: message)

    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <title>{@status} · Stagehand</title>
        <link rel="icon" href="/favicon.ico" />
        <link rel="stylesheet" href="/assets/app.css" />
      </head>
      <body>
        <main class="canvas canvas--plain">
          <p class="eyebrow">{@status}</p>
          <h1 class="display-1">{@heading}</h1>
          <p class="lede">{@message}</p>
          <p class="cluster">
            <a class="btn btn--primary" href="/dashboard">Go to dashboard</a>
            <a class="btn btn--secondary" href="/sign-in">Sign in</a>
          </p>
        </main>
      </body>
    </html>
    """
  end
end
