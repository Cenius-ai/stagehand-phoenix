ExUnit.start()

# Every test runs inside a database transaction that is rolled back afterwards.
Ecto.Adapters.SQL.Sandbox.mode(Stagehand.Repo, :manual)
