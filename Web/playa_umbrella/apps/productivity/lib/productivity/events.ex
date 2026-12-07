defmodule Productivity.Events do
  @moduledoc """
  Domain event structs broadcast for Productivity list and item changes.
  """

  defmodule ListAdded do
    @moduledoc false
    defstruct list: nil, log: nil
  end

  defmodule ListUpdated do
    @moduledoc false
    defstruct list: nil, log: nil
  end

  defmodule ListDeleted do
    @moduledoc false
    defstruct list: nil, log: nil
  end

  defmodule ItemAdded do
    @moduledoc false
    defstruct item: nil, log: nil
  end

  defmodule ItemUpdated do
    @moduledoc false
    defstruct item: nil, log: nil
  end

  defmodule ItemDeleted do
    @moduledoc false
    defstruct item: nil, log: nil
  end
end
