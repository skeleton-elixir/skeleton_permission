defmodule Skeleton.Permission do
  @moduledoc """
  Foundation for permission modules.

  Authorization is organized in two levels:

    1. The application's **base module** (e.g. `AppWeb.Permission`): implements
       the `c:context/1` callback, which builds the context shared by all
       permissions (current user, parameters and so on), and may define helper
       functions such as `logged_in?/1`.
    2. One **permission module** per resource (e.g. `AppWeb.UserPermission`):
       `use`s this module (usually through the base module's `use`) and defines
       the rules.

  ## Functions injected by `use Skeleton.Permission`

  All of them can be overridden:

  | Function | Default | Purpose |
  | --- | --- | --- |
  | `context(source, base_context)` | `%{}` | Adds data to the context. The result is merged over the base context. |
  | `check(permission, context)` | `false` | Tells whether the permission is granted. |
  | `permit(permission, context)` | the `context` itself | Returns the permitted parameters. |
  | `preload_data(context, permissions)` | the `context` itself | Loads data before a `check`. |
  | `preload_data(context, permissions, items)` | the `items` themselves | Loads data for a list of items in one go. |

  `use Skeleton.Permission` also imports `unpermit/2` and `include?/2`.

  ## Best practices

    * Make `check/2` always return `true` or `false`.
    * Define a `check/2` clause for every permission you check. Once you define
      the first one, the default no longer applies.
    * Define a `permit/2` clause for every permission used in `permit_params`.

  ## Example

      defmodule AppWeb.UserPermission do
        use Skeleton.Permission

        def check(:can_update, context) do
          context.current_user != nil && context.current_user.id == context.user.id
        end

        def permit(:can_update, context) do
          unpermit(context.params, [:admin])
        end
      end

  ## Where to use it

    * `Skeleton.Permission.Controller` - controllers (`Plug.Conn`)
    * `Skeleton.Permission.LiveView` - LiveViews
    * `Skeleton.Permission.View` - views and templates
    * `Skeleton.Permission.Test` - tests
  """

  @doc """
  Builds the base context for permissions.

  Implemented by the application's base module. Receives the source of the
  request (`Plug.Conn` in controllers and views, the socket in LiveView) and
  returns a map.

      @behaviour Skeleton.Permission

      def context(conn) do
        %{current_user: conn.assigns[:current_user], params: conn.params}
      end
  """
  @callback context(any()) :: map()

  defmacro __using__(_opts) do
    quote do
      import Skeleton.Permission

      def context(_, _), do: %{}

      def preload_data(context, _), do: context

      def preload_data(_, _, items), do: items

      def check(_, _), do: false

      def permit(_, context), do: context

      defoverridable context: 2, check: 2, permit: 2, preload_data: 2, preload_data: 3
    end
  end

  @doc """
  Removes from `params` the keys listed in `unpermitted`.

  Each key is removed both in its string and in its atom form, so the list may
  use either one. The function works on the keys of the given map; for nested
  parameters, such as `%{"user" => %{...}}`, apply it to the submap.

  Only use lists defined in code, because every name is converted to an atom.

  ## Examples

      iex> Skeleton.Permission.unpermit(%{"name" => "Ana", "admin" => true}, [:admin])
      %{"name" => "Ana"}

      iex> Skeleton.Permission.unpermit(%{name: "Ana", admin: true}, ["admin"])
      %{name: "Ana"}
  """
  @spec unpermit(map(), [atom() | String.t()]) :: map()
  def unpermit(params, unpermitted) do
    # Normalize to strings, then remove both forms of each key.
    string_params = Enum.map(unpermitted, &to_string/1)

    params
    |> Map.drop(string_params)
    |> Map.drop(Enum.map(string_params, &String.to_atom/1))
  end

  @doc """
  Tells whether **at least one** element of `b` is in `a`.

  Useful in `preload_data` to load an association only when a permission that
  depends on it was requested.

  ## Examples

      iex> Skeleton.Permission.include?([:can_update, :can_join], [:can_join, :can_leave])
      true

      iex> Skeleton.Permission.include?([:can_update], [:can_join])
      false

      iex> Skeleton.Permission.include?([:can_update], [])
      false
  """
  @spec include?(list(), list()) :: boolean()
  def include?(a, b) do
    # `--` is right associative: `a -- (a -- b)` is the intersection of `a` and `b`.
    length(a -- (a -- b)) > 0
  end
end
