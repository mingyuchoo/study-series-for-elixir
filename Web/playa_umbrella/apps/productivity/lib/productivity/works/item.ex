defmodule Productivity.Works.Item do
  use Ecto.Schema
  import Ecto.Changeset

  alias Playa.Accounts.User
  alias Productivity.Works.List

  @schema_prefix :productivity
  schema "items" do
    field :title, :string
    field :description, :string
    field :status, Ecto.Enum, values: [:todo, :doing, :done], default: :todo

    belongs_to :user, User, on_replace: :delete
    belongs_to :list, List

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(item, attrs) do
    item
    |> cast(attrs, [:title, :description, :status, :user_id, :list_id])
    |> validate_required([:title, :description, :status, :user_id, :list_id])
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:list)
  end

  def status_values do
    [:todo, :doing, :done]
  end
end
