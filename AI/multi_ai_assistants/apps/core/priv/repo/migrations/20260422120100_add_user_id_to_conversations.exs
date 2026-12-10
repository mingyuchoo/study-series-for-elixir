defmodule Core.Repo.Migrations.AddUserIdToConversations do
  use Ecto.Migration

  def change do
    execute "DELETE FROM messages", ""
    execute "DELETE FROM agent_interactions", ""
    execute "DELETE FROM agent_tasks", ""
    execute "DELETE FROM agent_memories", ""
    execute "DELETE FROM conversations", ""

    alter table(:conversations) do
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false
    end

    create index(:conversations, [:user_id])
  end
end
