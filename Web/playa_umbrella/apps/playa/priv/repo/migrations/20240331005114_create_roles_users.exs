defmodule Playa.Repo.Migrations.CreateRolesUsers do
  use Ecto.Migration

  def change do
    create table(:roles_users, prefix: :playa) do
      add :role_id, references(:roles, prefix: :playa, on_delete: :delete_all), null: false
      add :user_id, references(:users, prefix: :playa, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:roles_users, [:role_id, :user_id], prefix: :playa)
  end
end
