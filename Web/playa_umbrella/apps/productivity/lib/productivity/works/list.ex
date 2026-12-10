defmodule Productivity.Works.List do
  use Ecto.Schema
  import Ecto.Changeset

  alias Playa.Accounts.User
  alias Productivity.Works.Item

  @schema_prefix :productivity
  schema "lists" do
    field :title, :string
    field :item_count, :integer, default: 0

    belongs_to :user, User, on_replace: :delete

    has_many :items, Item

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(list, attrs) do
    list
    |> cast(attrs, [:title, :item_count, :user_id])
    |> validate_required([:title, :user_id])
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:items)
  end
end
