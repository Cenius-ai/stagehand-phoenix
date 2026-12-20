defmodule StagehandWeb.Format do
  @moduledoc "Presentation helpers shared by the LiveViews (dates, times, labels)."

  @months ~w(Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec)

  def date(nil), do: "—"

  def date(%Date{} = date), do: Calendar.strftime(date, "%a %-d %b %Y")

  def short_date(nil), do: "—"
  def short_date(%Date{} = date), do: Calendar.strftime(date, "%-d %b")

  def time(nil), do: "—"
  def time(%Time{} = time), do: Calendar.strftime(time, "%H:%M")

  def time_range(%Time{} = start_time, %Time{} = end_time) do
    "#{time(start_time)}–#{time(end_time)}"
  end

  def time_range(start_time, end_time), do: "#{time(start_time)}–#{time(end_time)}"

  @doc "Human day label: Today, Tomorrow, or a dated label with the distance."
  def day_label(%Date{} = date) do
    case Date.diff(date, Date.utc_today()) do
      0 -> "Today"
      1 -> "Tomorrow"
      -1 -> "Yesterday"
      days when days > 1 -> "#{date(date)} · in #{days} days"
      days -> "#{date(date)} · #{abs(days)} days ago"
    end
  end

  def day_label(_), do: "—"

  def date_range(nil, nil), do: "Dates to be confirmed"
  def date_range(start_date, nil), do: "Opens #{date(start_date)}"
  def date_range(nil, end_date), do: "Closes #{date(end_date)}"

  def date_range(%Date{} = start_date, %Date{} = end_date) do
    "#{month_day(start_date)} – #{month_day(end_date)} #{end_date.year}"
  end

  defp month_day(%Date{month: month, day: day}), do: "#{Enum.at(@months, month - 1)} #{day}"

  @doc "Elapsed time from the run timer, as mm:ss (or h:mm:ss past an hour)."
  def elapsed(seconds) when is_integer(seconds) and seconds >= 0 do
    hours = div(seconds, 3600)
    minutes = div(rem(seconds, 3600), 60)
    secs = rem(seconds, 60)

    if hours > 0 do
      :io_lib.format("~2..0B:~2..0B:~2..0B", [hours, minutes, secs]) |> to_string()
    else
      :io_lib.format("~2..0B:~2..0B", [minutes, secs]) |> to_string()
    end
  end

  def elapsed(_), do: "00:00"

  @doc "Pill tone for a prop status."
  def prop_tone("available"), do: "ok"
  def prop_tone("checked_out"), do: "info"
  def prop_tone("damaged"), do: "warn"
  def prop_tone("lost"), do: "bad"
  def prop_tone(_), do: "muted"

  @doc "Pill tone for a production status."
  def production_tone("planning"), do: "muted"
  def production_tone("rehearsing"), do: "info"
  def production_tone("running"), do: "ok"
  def production_tone("closed"), do: "bad"
  def production_tone(_), do: "muted"

  def cue_tone("lighting"), do: "warn"
  def cue_tone("sound"), do: "info"
  def cue_tone(_), do: "muted"

  def cue_type_icon("lighting"), do: "lighting"
  def cue_type_icon("sound"), do: "sound"
  def cue_type_icon(_), do: "sheet"

  def role_label(nil), do: "Cast"
  def role_label(role), do: role

  @doc "Pluralise a noun against a count."
  def count_label(1, noun), do: "1 #{noun}"
  def count_label(count, noun), do: "#{count} #{noun}s"
end
