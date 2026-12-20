defmodule Stagehand.Fixtures do
  @moduledoc "Small factory helpers shared by the tests. All data is realistic but disposable."

  alias Stagehand.{Accounts, CueSheets, Productions, Props, Rehearsals}

  def unique_email(prefix \\ "user") do
    "#{prefix}-#{System.unique_integer([:positive])}@stagehand.test"
  end

  def user_fixture(attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        "name" => "Test Person #{System.unique_integer([:positive])}",
        "email" => unique_email(),
        "password" => "stagehand-test"
      })

    role = Map.get(attrs, "role", "cast")

    {:ok, user} = Accounts.register_user(attrs, role: role)
    user
  end

  def admin_fixture(attrs \\ %{}) do
    user_fixture(Map.put(attrs, "role", "admin"))
  end

  def production_fixture(attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        "title" => "Test Production #{System.unique_integer([:positive])}",
        "playwright" => "A Playwright",
        "venue" => "The Test Theatre",
        "start_date" => Date.to_iso8601(Date.add(Date.utc_today(), 14)),
        "end_date" => Date.to_iso8601(Date.add(Date.utc_today(), 40)),
        "status" => "rehearsing",
        "description" => "A production created by the test suite."
      })

    {:ok, production} = Productions.create_production(attrs)
    production
  end

  def prop_fixture(production, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        "name" => "Test Prop #{System.unique_integer([:positive])}",
        "category" => "Hand prop",
        "status" => "available",
        "location" => "Prop table",
        "quantity" => 1,
        "notes" => "Created by the test suite."
      })

    {:ok, prop} = Props.create_prop(production.id, attrs)
    prop
  end

  def cue_sheet_fixture(production, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        "name" => "Act #{System.unique_integer([:positive])}",
        "description" => "A cue sheet from the test suite."
      })

    {:ok, cue_sheet} = CueSheets.create_cue_sheet(production.id, attrs)
    cue_sheet
  end

  def scene_fixture(cue_sheet, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        "number" => "#{System.unique_integer([:positive])}",
        "title" => "A scene from the test suite"
      })

    {:ok, scene} = CueSheets.create_scene(cue_sheet.id, attrs)
    scene
  end

  def cue_fixture(scene, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        "cue_number" => "LX #{System.unique_integer([:positive])}",
        "cue_type" => "lighting",
        "description" => "Bring the stage to a warm wash.",
        "standby_text" => "Standby the cue."
      })

    {:ok, cue} = CueSheets.create_cue(scene.id, attrs)
    cue
  end

  def rehearsal_fixture(production, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        "date" => Date.to_iso8601(Date.add(Date.utc_today(), 3)),
        "start_time" => "18:30",
        "end_time" => "21:30",
        "location" => "Rehearsal Room 1",
        "notes" => "Notes from the test suite."
      })

    {:ok, rehearsal} = Rehearsals.create_rehearsal(production.id, attrs)
    rehearsal
  end

  def call_time_fixture(rehearsal, user, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        "call_time" => "18:00",
        "notes" => nil
      })

    {:ok, call_time} =
      Rehearsals.create_call_time(rehearsal.id, user.id, attrs["call_time"], attrs["notes"])

    call_time
  end
end
