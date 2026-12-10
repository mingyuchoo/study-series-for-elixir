defmodule Productivity.Repo.Migrations.CreateLists do
  use Ecto.Migration

  def change do
    create table(:lists, prefix: :productivity) do
      add :title, :string
      add :item_count, :integer, null: false, default: 0

      add :user_id, :integer, null: true

      timestamps(type: :utc_datetime)
    end

    create index(:lists, [:user_id], prefix: :productivity)
  end
end
