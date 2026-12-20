defmodule Stagehand.Seeds do
  @moduledoc """
  Idempotent demo data for Stagehand.

  Everything here is check-before-insert, so `mix ecto.seed` can run as often as
  you like. The app also calls `run_if_empty/0` on boot so a fresh clone serves a
  populated workspace immediately.

  Dates are relative to today, so the schedule always looks current.
  """

  alias Stagehand.{
    Accounts,
    CueSheets,
    Productions,
    Props,
    Rehearsals,
    Repo
  }

  alias Stagehand.Accounts.User
  alias Stagehand.CueSheets.{Cue, CueSheet, Scene}
  alias Stagehand.Productions.{Production, ProductionMember}
  alias Stagehand.Props.Prop
  alias Stagehand.Rehearsals.{CallTime, Rehearsal}

  @cast_password "stagehand"

  @demo_user %{
    name: "Cenius Rookwood",
    email: "cenius@cenius.ai",
    password: "cenius",
    role: "admin"
  }

  @cast_people [
    %{name: "Nadia Okonkwo", email: "nadia@stagehand.dev"},
    %{name: "Tomás Beltrán", email: "tomas@stagehand.dev"},
    %{name: "Priya Raghunathan", email: "priya@stagehand.dev"},
    %{name: "Marcus Alderidge", email: "marcus@stagehand.dev"},
    %{name: "Elena Farrow", email: "elena@stagehand.dev"},
    %{name: "Jonah Whitfield", email: "jonah@stagehand.dev"},
    %{name: "Grace Adeyemi", email: "grace@stagehand.dev"},
    %{name: "Ravi Chandrasekhar", email: "ravi@stagehand.dev"},
    %{name: "Hattie Lindqvist", email: "hattie@stagehand.dev"}
  ]

  @doc "Seeds the whole demo workspace. Safe to re-run."
  def run do
    users = seed_users()
    productions = seed_productions()
    seed_roster(users, productions)
    seed_props(productions)
    seed_cue_sheets(productions)
    seed_rehearsals(users, productions)
    :ok
  end

  @doc "Seeds only when there is no data yet (used on the boot path)."
  def run_if_empty do
    if Repo.aggregate(Production, :count) == 0 do
      run()
    else
      :ok
    end
  end

  ## Users

  defp seed_users do
    [demo_account() | Enum.map(@cast_people, &Map.put(&1, :role, "cast"))]
    |> Enum.map(&upsert_user!/1)
    |> Map.new(&{&1.email, &1})
  end

  defp demo_account do
    configured = Application.get_env(:stagehand, :demo_account, %{})

    @demo_user
    |> Map.merge(Map.take(configured, [:name, :email, :password]))
    |> Map.put(:role, "admin")
  end

  defp upsert_user!(%{email: email} = attrs) do
    case Accounts.get_user_by_email(email) do
      %User{} = user ->
        user

      nil ->
        case Accounts.register_user(
               %{
                 "name" => attrs.name,
                 "email" => email,
                 "password" => Map.get(attrs, :password, @cast_password)
               },
               role: attrs.role
             ) do
          {:ok, user} ->
            user

          {:error, changeset} ->
            raise "seeding failed for #{email}: #{inspect(changeset.errors)}"
        end
    end
  end

  ## Productions

  defp seed_productions do
    today = Date.utc_today()

    [
      %{
        title: "A Midsummer Night's Dream",
        playwright: "William Shakespeare",
        venue: "The Lantern Theatre — Main House",
        status: "rehearsing",
        start_date: Date.add(today, 21),
        end_date: Date.add(today, 45),
        description:
          "The season opener. Rehearsals run in Studio 2 until the fit-up, then the company moves onto the main stage for technicals."
      },
      %{
        title: "The Glass Menagerie",
        playwright: "Tennessee Williams",
        venue: "The Lantern Theatre — Studio 2",
        status: "planning",
        start_date: Date.add(today, 70),
        end_date: Date.add(today, 95),
        description:
          "Studio season. Casting is confirmed; design presentations are booked for the end of the month."
      },
      %{
        title: "Blood Wedding",
        playwright: "Federico García Lorca (trans. Jo Clifford)",
        venue: "Riverside Playhouse",
        status: "running",
        start_date: Date.add(today, -10),
        end_date: Date.add(today, 12),
        description:
          "Currently in performance. Notes sessions after each show; understudies covered the Tuesday matinee."
      }
    ]
    |> Enum.map(&upsert_production/1)
    |> Map.new(&{&1.title, &1})
  end

  defp upsert_production(attrs) do
    case Repo.get_by(Production, title: attrs.title) do
      %Production{} = production ->
        production

      nil ->
        {:ok, production} =
          attrs
          |> Map.new(fn {key, value} -> {to_string(key), value} end)
          |> Productions.create_production()

        production
    end
  end

  ## Roster

  defp seed_roster(users, productions) do
    dream = Map.fetch!(productions, "A Midsummer Night's Dream")
    menagerie = Map.fetch!(productions, "The Glass Menagerie")
    blood = Map.fetch!(productions, "Blood Wedding")

    entries = [
      {dream, "cenius@cenius.ai", "Stage Manager", nil},
      {dream, "nadia@stagehand.dev", "Actor", "Hermia"},
      {dream, "tomas@stagehand.dev", "Actor", "Lysander"},
      {dream, "priya@stagehand.dev", "Actor", "Puck"},
      {dream, "ravi@stagehand.dev", "Actor", "Bottom"},
      {dream, "grace@stagehand.dev", "Understudy", "Helena"},
      {dream, "elena@stagehand.dev", "Lighting Operator", nil},
      {dream, "jonah@stagehand.dev", "Sound Operator", nil},
      {dream, "marcus@stagehand.dev", "Assistant Stage Manager", nil},
      {dream, "hattie@stagehand.dev", "Wardrobe", nil},
      {menagerie, "nadia@stagehand.dev", "Actor", "Laura"},
      {menagerie, "tomas@stagehand.dev", "Actor", "Tom"},
      {menagerie, "cenius@cenius.ai", "Director", nil},
      {blood, "hattie@stagehand.dev", "Actor", "The Bride"},
      {blood, "ravi@stagehand.dev", "Actor", "Leonardo"},
      {blood, "elena@stagehand.dev", "Lighting Operator", nil},
      {blood, "marcus@stagehand.dev", "Stage Manager", nil}
    ]

    Enum.each(entries, fn {production, email, role_name, character_name} ->
      user = Map.fetch!(users, email)

      case Repo.get_by(ProductionMember, production_id: production.id, user_id: user.id) do
        nil ->
          {:ok, _member} =
            Productions.add_member(production.id, user.id, role_name, character_name)

        _existing ->
          :ok
      end
    end)
  end

  ## Props

  defp seed_props(productions) do
    props_by_production()
    |> Enum.each(fn {title, props} ->
      production = Map.fetch!(productions, title)

      Enum.each(props, fn props_attrs ->
        case Repo.get_by(Prop, production_id: production.id, name: props_attrs.name) do
          nil ->
            {:ok, _prop} = Props.create_prop(production.id, props_attrs)

          _existing ->
            :ok
        end
      end)
    end)
  end

  defp props_by_production do
    [
      {"A Midsummer Night's Dream",
       [
         %{name: "Fairy crown (silver)", category: "Costume accessory", status: "available", location: "Wardrobe rail 3", quantity: 1, notes: "Titania. Snags on the bower canopy — handled with care."},
         %{name: "Love-in-idleness flower", category: "Hand prop", status: "checked_out", location: "Puck's pouch, stage left", quantity: 3, notes: "Two spares in the prop table drawer."},
         %{name: "Mechanicals' lantern", category: "Practical", status: "available", location: "Prop table, stage right", quantity: 1, notes: "Battery pack charged after every run."},
         %{name: "Bottom's ass head", category: "Costume accessory", status: "available", location: "Wig room shelf B", quantity: 1, notes: "Two hair ties needed per fitting."},
         %{name: "Wooden bench", category: "Furniture", status: "available", location: "Stage left wing", quantity: 1, notes: "Rattles on the thrust — felt pads fitted."},
         %{name: "Hermia's letters (bundle)", category: "Hand prop", status: "available", location: "Props cabinet 1", quantity: 2, notes: "Aged with cold tea, kept flat."},
         %{name: "Titania's bower canopy", category: "Set dressing", status: "available", location: "Fly floor", quantity: 1, notes: "Ground row of ivy travels with it."},
         %{name: "Rustic wine jug", category: "Hand prop", status: "checked_out", location: "Rehearsal room 2", quantity: 2, notes: "Used in the mechanicals' scene."},
         %{name: "Practice sword", category: "Weapon", status: "damaged", location: "Props cabinet 2", quantity: 1, notes: "Blade bent at the guard — awaiting replacement."},
         %{name: "Confetti cannons (pair)", category: "Consumable", status: "available", location: "Stage management desk", quantity: 2, notes: "Fired by the ASM at the wedding feast."},
         %{name: "Toy piano (practical)", category: "Practical", status: "lost", location: "Unknown since the Tuesday matinee", quantity: 1, notes: "Reported missing after the schools performance."},
         %{name: "Silk ribbon set", category: "Set dressing", status: "available", location: "Wardrobe rail 1", quantity: 6, notes: "Used on the bower posts."}
       ]},
      {"The Glass Menagerie",
       [
         %{name: "Glass menagerie unicorn", category: "Hand prop", status: "available", location: "Design room cabinet", quantity: 1, notes: "Fragile — original with a 3D-printed understudy."},
         %{name: "Portable gramophone", category: "Practical", status: "available", location: "Studio 2 stores", quantity: 1, notes: "Sourced from the props hire depot."},
         %{name: "Fire escape candelabra", category: "Set dressing", status: "available", location: "Design room shelf 2", quantity: 1, notes: "Battery candles only — no naked flame in the studio."},
         %{name: "Typewriter (Underwood)", category: "Practical", status: "damaged", location: "Design room cabinet", quantity: 1, notes: "Carriage return sticks; riband needs replacing."},
         %{name: "Laura's photograph frame", category: "Set dressing", status: "available", location: "Design room shelf 1", quantity: 1, notes: "Original 1930s frame from the archive."}
       ]},
      {"Blood Wedding",
       [
         %{name: "Bridal knife", category: "Weapon", status: "checked_out", location: "Quick-change table, stage right", quantity: 1, notes: "Blunt stage prop; logged in and out by the ASM."},
         %{name: "Orange blossom wreath", category: "Hand prop", status: "available", location: "Wig room shelf A", quantity: 2, notes: "One spare pinned behind the quick-change rail."},
         %{name: "Wooden chairs (pair)", category: "Furniture", status: "available", location: "Backstage crossover", quantity: 2, notes: "Used in the wedding tableau."},
         %{name: "Water jug and clay cups", category: "Hand prop", status: "available", location: "Props table, stage left", quantity: 4, notes: "Chipped cup replaced on the 6th."},
         %{name: "Horse bridle", category: "Set dressing", status: "available", location: "Props cabinet", quantity: 1, notes: "Cleaned with leather balm weekly."},
         %{name: "Cold fire effect canisters", category: "Consumable", status: "available", location: "Stage management desk", quantity: 3, notes: "Held for the Act Three wedding sequence."}
       ]}
    ]
  end

  ## Cue sheets

  defp seed_cue_sheets(productions) do
    cue_sheets_by_production()
    |> Enum.each(fn {title, sheets} ->
      production = Map.fetch!(productions, title)

      Enum.with_index(sheets, 1)
      |> Enum.each(fn {sheet_attrs, position} ->
        cue_sheet = upsert_cue_sheet(production, sheet_attrs, position)

        Enum.with_index(sheet_attrs.scenes, 1)
        |> Enum.each(fn {scene_attrs, scene_position} ->
          scene = upsert_scene(cue_sheet, scene_attrs, scene_position)

          Enum.with_index(scene_attrs.cues, 1)
          |> Enum.each(fn {cue_attrs, cue_position} ->
            upsert_cue(scene, cue_attrs, cue_position)
          end)
        end)
      end)
    end)
  end

  defp upsert_cue_sheet(production, attrs, position) do
    case Repo.get_by(CueSheet, production_id: production.id, name: attrs.name) do
      %CueSheet{} = cue_sheet ->
        cue_sheet

      nil ->
        {:ok, cue_sheet} =
          CueSheets.create_cue_sheet(production.id, %{
            name: attrs.name,
            description: attrs.description,
            position: position
          })

        cue_sheet
    end
  end

  defp upsert_scene(cue_sheet, attrs, position) do
    case Repo.get_by(Scene, cue_sheet_id: cue_sheet.id, number: attrs.number) do
      %Scene{} = scene ->
        scene

      nil ->
        {:ok, scene} =
          CueSheets.create_scene(cue_sheet.id, %{
            number: attrs.number,
            title: attrs.title,
            position: position
          })

        scene
    end
  end

  defp upsert_cue(scene, attrs, position) do
    case Repo.get_by(Cue, scene_id: scene.id, cue_number: attrs.cue_number) do
      %Cue{} ->
        :ok

      nil ->
        {:ok, _cue} = CueSheets.create_cue(scene.id, Map.put(attrs, :position, position))
        :ok
    end
  end

  defp cue_sheets_by_production do
    [
      {"A Midsummer Night's Dream",
       [
         %{
           name: "Act One",
           description: "Pre-show to the interval. Follow spot on the bower for the fairy scenes.",
           scenes: [
             %{
               number: "1",
               title: "The wood near Athens",
               cues: [
                 %{cue_number: "LX 1", cue_type: "lighting", description: "Pre-set to moonlight blue, 40% on the cyc.", standby_text: "Standby LX 1, pre-set, then open the house."},
                 %{cue_number: "SND 1", cue_type: "sound", description: "Wind bed in, low, under the opening speech.", standby_text: "Standby sound 1 as the ASM calls the five."},
                 %{cue_number: "LX 2", cue_type: "lighting", description: "Bring the wood up to full with a slow 12-count.", standby_text: "Standby LX 2 on the top of the scene."},
                 %{cue_number: "SND 2", cue_type: "sound", description: "Distant nightingale, then out under the text.", standby_text: "Standby sound 2 on 'I know a bank'."}
               ]
             },
             %{
               number: "2",
               title: "Titania's bower",
               cues: [
                 %{cue_number: "LX 3", cue_type: "lighting", description: "Warm special on the bower, everything else to 25%.", standby_text: "Standby LX 3 as Titania enters with the fairies."},
                 %{cue_number: "SND 3", cue_type: "sound", description: "Lullaby theme, sung live — fold the bed under the vocal.", standby_text: "Standby sound 3 under the lullaby."},
                 %{cue_number: "LX 4", cue_type: "lighting", description: "Snap to black on the fairy exit, hold four.", standby_text: "Standby LX 4, on the last fairy out."},
                 %{cue_number: "LX 5", cue_type: "lighting", description: "Fairy glow, shimmer at 20%, gobo rotation on.", standby_text: "Standby LX 5 on Bottom's entrance."}
               ]
             },
             %{
               number: "3",
               title: "The mechanicals rehearse",
               cues: [
                 %{cue_number: "LX 6", cue_type: "lighting", description: "Flat working light over the rehearsal platform.", standby_text: "Standby LX 6 once the rustics find their places."},
                 %{cue_number: "SND 4", cue_type: "sound", description: "Practical — the toy piano jingle, played live.", standby_text: "Standby the piano practical, sound 4."},
                 %{cue_number: "LX 7", cue_type: "lighting", description: "Chase the lantern across the platform on the chase call.", standby_text: "Standby LX 7 for the lantern business."},
                 %{cue_number: "SND 5", cue_type: "sound", description: "Puck's motif, sting, then the wind returns.", standby_text: "Standby sound 5 on Puck's line."}
               ]
             },
             %{
               number: "4",
               title: "The lovers' quarrel",
               cues: [
                 %{cue_number: "LX 8", cue_type: "lighting", description: "Cross-fade to a hot amber, four moving heads to the diagonal.", standby_text: "Standby LX 8 as the lovers square up."},
                 %{cue_number: "LX 9", cue_type: "lighting", description: "Lightning flash, three hits of 6 frames.", standby_text: "Standby LX 9, three flashes on the storm build."},
                 %{cue_number: "SND 6", cue_type: "sound", description: "Storm build, thunder hit on the third flash.", standby_text: "Standby sound 6 with the storm."},
                 %{cue_number: "LX 10", cue_type: "lighting", description: "Interval preset: house to half, cyc to dusk.", standby_text: "Standby LX 10, interval, at the end of the quarrel."}
               ]
             }
           ]
         },
         %{
           name: "Act Two",
           description: "Interval to the curtain call and the walk-out.",
           scenes: [
             %{
               number: "5",
               title: "The wedding feast",
               cues: [
                 %{cue_number: "LX 11", cue_type: "lighting", description: "House to half, then the feast reveal on the second bell.", standby_text: "Standby LX 11 for the top of the act."},
                 %{cue_number: "SND 7", cue_type: "sound", description: "Company fanfare, live trumpet to the front of house.", standby_text: "Standby sound 7 as the bells go."},
                 %{cue_number: "LX 12", cue_type: "lighting", description: "Babies' eyes down to 40%, follow spot to the downstage edge.", standby_text: "Standby LX 12 on Puck's epilogue."},
                 %{cue_number: "SND 8", cue_type: "sound", description: "Confetti hit with the sound sting on the final couplet.", standby_text: "Standby sound 8 and the confetti on the last line."}
               ]
             },
             %{
               number: "6",
               title: "The fairy blessing",
               cues: [
                 %{cue_number: "LX 13", cue_type: "lighting", description: "Full wood re-set, fairy glow to 100% with gobos out.", standby_text: "Standby LX 13 on Titania's blessing."},
                 %{cue_number: "SND 9", cue_type: "sound", description: "Blessing theme, then out under the applause.", standby_text: "Standby sound 9 under the closing speech."}
               ]
             },
             %{
               number: "7",
               title: "Curtain call and walk-out",
               cues: [
                 %{cue_number: "LX 14", cue_type: "lighting", description: "Full front-of-house wash, house lights to half.", standby_text: "Standby LX 14 for the call."},
                 %{cue_number: "LX 15", cue_type: "lighting", description: "House up to full, stage to a warm border.", standby_text: "Standby LX 15 on the last bow."},
                 %{cue_number: "SND 10", cue_type: "sound", description: "Walk-out playlist, first track from the top.", standby_text: "Standby sound 10 as the audience leaves."}
               ]
             }
           ]
         }
       ]},
      {"Blood Wedding",
       [
         %{
           name: "Pre-show and Act One",
           description: "Running sheet for the performance weeks: pre-show checks through the wedding tableau.",
           scenes: [
             %{
               number: "P",
               title: "Pre-show and house open",
               cues: [
                 %{cue_number: "LX 1", cue_type: "lighting", description: "Pre-set to the deep orange wash, house to full.", standby_text: "Standby LX 1 forty-five minutes before the house opens."},
                 %{cue_number: "SND 1", cue_type: "sound", description: "Flamenco playlist in the foyer, quiet under the tannoy.", standby_text: "Standby sound 1 with the house open."},
                 %{cue_number: "LX 2", cue_type: "lighting", description: "House to half, pre-set to half, five-minute call.", standby_text: "Standby LX 2 on the five."}
               ]
             },
             %{
               number: "1",
               title: "The wedding",
               cues: [
                 %{cue_number: "LX 3", cue_type: "lighting", description: "Blackout, then the bare-room special on the Mother.", standby_text: "Standby LX 3, the show call."},
                 %{cue_number: "SND 2", cue_type: "sound", description: "Guitar underscoring for the opening monologue.", standby_text: "Standby sound 2 as the Mother speaks."},
                 %{cue_number: "LX 4", cue_type: "lighting", description: "Tableau special: side booms up, cyc to the cold gobo.", standby_text: "Standby LX 4 for the wedding invitation tableau."}
               ]
             }
           ]
         }
       ]}
    ]
  end

  ## Rehearsals and call times

  defp seed_rehearsals(users, productions) do
    rehearsals_by_production()
    |> Enum.each(fn {title, rehearsals} ->
      production = Map.fetch!(productions, title)

      Enum.each(rehearsals, fn attrs ->
        rehearsal = upsert_rehearsal(production, attrs)

        Enum.each(attrs.calls, fn {email, call_time, notes} ->
          user = Map.fetch!(users, email)
          upsert_call_time(rehearsal, user, call_time, notes)
        end)
      end)
    end)
  end

  defp upsert_rehearsal(production, attrs) do
    date = Date.add(Date.utc_today(), attrs.day_offset)

    case Repo.get_by(Rehearsal, production_id: production.id, date: date, start_time: attrs.start_time) do
      %Rehearsal{} = rehearsal ->
        rehearsal

      nil ->
        {:ok, rehearsal} =
          Rehearsals.create_rehearsal(production.id, %{
            date: date,
            start_time: attrs.start_time,
            end_time: attrs.end_time,
            location: attrs.location,
            notes: attrs.notes
          })

        rehearsal
    end
  end

  defp upsert_call_time(rehearsal, user, call_time, notes) do
    case Repo.get_by(CallTime, rehearsal_id: rehearsal.id, user_id: user.id) do
      %CallTime{} ->
        :ok

      nil ->
        {:ok, _call_time} = Rehearsals.create_call_time(rehearsal.id, user.id, call_time, notes)
        :ok
    end
  end

  defp rehearsals_by_production do
    [
      {"A Midsummer Night's Dream",
       [
         %{
           day_offset: 2,
           start_time: ~T[18:30:00],
           end_time: ~T[21:30:00],
           location: "Rehearsal Room 2",
           notes: "Work the lovers' quarrel with fights. Bring the practice swords.",
           calls: [
             {"cenius@cenius.ai", ~T[17:45:00], "Set the room, calls sheet on the door."},
             {"nadia@stagehand.dev", ~T[18:00:00], "Fight call with Tomás before the room opens."},
             {"tomas@stagehand.dev", ~T[18:00:00], "Fight call with Nadia."},
             {"priya@stagehand.dev", ~T[18:30:00], "Puck's scenes from the top of the act."},
             {"grace@stagehand.dev", ~T[18:30:00], "Cover Helena so she can watch."},
             {"ravi@stagehand.dev", ~T[19:30:00], nil}
           ]
         },
         %{
           day_offset: 4,
           start_time: ~T[18:00:00],
           end_time: ~T[21:00:00],
           location: "Rehearsal Room 2",
           notes: "Mechanicals' scenes with the practical lantern and toy piano.",
           calls: [
             {"cenius@cenius.ai", ~T[17:30:00], "Prop table set up with the lantern."},
             {"ravi@stagehand.dev", ~T[17:45:00], nil},
             {"priya@stagehand.dev", ~T[18:00:00], nil},
             {"jonah@stagehand.dev", ~T[18:00:00], "Run the piano practical and check the battery pack."},
             {"nadia@stagehand.dev", ~T[19:15:00], nil}
           ]
         },
         %{
           day_offset: 7,
           start_time: ~T[17:00:00],
           end_time: ~T[21:00:00],
           location: "Studio 2 (in the round)",
           notes: "First stagger-through in the round. Full company, costume bits.",
           calls: [
             {"cenius@cenius.ai", ~T[16:15:00], "Mark the round with tape before the company arrives."},
             {"marcus@stagehand.dev", ~T[16:15:00], "Assist with the floor marking."},
             {"nadia@stagehand.dev", ~T[16:45:00], nil},
             {"tomas@stagehand.dev", ~T[16:45:00], nil},
             {"priya@stagehand.dev", ~T[17:00:00], nil},
             {"ravi@stagehand.dev", ~T[17:00:00], nil},
             {"grace@stagehand.dev", ~T[17:00:00], nil},
             {"hattie@stagehand.dev", ~T[17:30:00], "Bring the fairy costumes for a fitting after the run."}
           ]
         },
         %{
           day_offset: 9,
           start_time: ~T[18:30:00],
           end_time: ~T[22:00:00],
           location: "Main House",
           notes: "Tech: lighting and sound cues 1 to 10 with the operator desks.",
           calls: [
             {"cenius@cenius.ai", ~T[17:45:00], "Call the cues from the desk."},
             {"elena@stagehand.dev", ~T[18:00:00], "Lighting desk, cue stack 1 to 10."},
             {"jonah@stagehand.dev", ~T[18:00:00], "Sound desk and the wind bed."},
             {"nadia@stagehand.dev", ~T[18:15:00], "On stage for the top of the show."},
             {"tomas@stagehand.dev", ~T[18:15:00], nil},
             {"priya@stagehand.dev", ~T[18:30:00], nil}
           ]
         },
         %{
           day_offset: 12,
           start_time: ~T[13:00:00],
           end_time: ~T[17:30:00],
           location: "Main House",
           notes: "Dress rehearsal with the full company, both acts and the call.",
           calls: [
             {"cenius@cenius.ai", ~T[12:00:00], "Notes session straight after the run."},
             {"marcus@stagehand.dev", ~T[12:00:00], nil},
             {"hattie@stagehand.dev", ~T[11:30:00], "Costume check before the half."},
             {"nadia@stagehand.dev", ~T[12:30:00], nil},
             {"tomas@stagehand.dev", ~T[12:30:00], nil},
             {"priya@stagehand.dev", ~T[12:30:00], nil},
             {"ravi@stagehand.dev", ~T[12:30:00], nil},
             {"grace@stagehand.dev", ~T[12:30:00], nil},
             {"elena@stagehand.dev", ~T[11:45:00], "Focus top-up at 11:45."},
             {"jonah@stagehand.dev", ~T[11:45:00], nil}
           ]
         }
       ]},
      {"Blood Wedding",
       [
         %{
           day_offset: 1,
           start_time: ~T[15:00:00],
           end_time: ~T[17:00:00],
           location: "Riverside Playhouse",
           notes: "Notes session on the wedding tableau, then the knife quick-change.",
           calls: [
             {"cenius@cenius.ai", ~T[14:30:00], nil},
             {"hattie@stagehand.dev", ~T[14:45:00], "Quick-change rehearsal first."},
             {"ravi@stagehand.dev", ~T[15:00:00], nil},
             {"marcus@stagehand.dev", ~T[14:30:00], "Check the prop log before the session."},
             {"elena@stagehand.dev", ~T[14:30:00], nil}
           ]
         },
         %{
           day_offset: 3,
           start_time: ~T[18:15:00],
           end_time: ~T[19:00:00],
           location: "Riverside Playhouse — stage",
           notes: "Understudy run before the evening performance. Full notes afterwards.",
           calls: [
             {"grace@stagehand.dev", ~T[17:45:00], "Covering the Bride."},
             {"cenius@cenius.ai", ~T[18:00:00], nil},
             {"marcus@stagehand.dev", ~T[18:00:00], nil}
           ]
         }
       ]}
    ]
  end
end
