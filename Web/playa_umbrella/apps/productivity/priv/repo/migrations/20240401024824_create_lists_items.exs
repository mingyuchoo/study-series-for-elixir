defmodule Productivity.Repo.Migrations.CreateListsItems do
  use Ecto.Migration

  def change do
    create table(:lists_items, prefix: :productivity) do
      add :list_id, references(:lists, on_delete: :delete_all), null: false
      add :item_id, references(:items, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:lists_items, [:list_id, :item_id], prefix: :productivity)
  end
end
