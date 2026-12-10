defmodule Core.Repo.Migrations.AddVisibilityToMessages do
  use Ecto.Migration

  def up do
    alter table(:messages) do
      add :visibility, :string, default: "user_facing", null: false
    end

    flush()

    execute("UPDATE messages SET visibility = 'user_facing' WHERE role = 'user'")
    execute("UPDATE messages SET visibility = 'final' WHERE role = 'assistant'")

    create index(:messages, [:conversation_id, :visibility])
  end

  def down do
    drop index(:messages, [:conversation_id, :visibility])

    alter table(:messages) do
      remove :visibility
    end
  end
end
