# About Skeleton Permission

[English](README.md) | [Português (Brasil)](README.pt-BR.md)

Skeleton Permission helps you manage all the authorization in your system,
whether through a `Controller`, a `Resolver (Absinthe)`, a `View` or a `LiveView`.

Besides the standard check, it provides a mechanism to preload data, avoiding
N+1 queries when you need to check several permissions for several objects in a loop.

Another feature is parameter permission, which lets you filter the parameters
accepted by the `Controller`.

There is no dedicated Absinthe adapter: in the resolver, build the context and call
the permission module's `check/2` directly.

## Installation

```elixir
# mix.exs

def deps do
  [
    # Version published on Hex
    {:skeleton_permission, "~> 2.1"}

    # or the version on the main branch (see the CHANGELOG for the differences)
    # {:skeleton_permission, github: "skeleton-elixir/skeleton_permission"}
  ]
end
```

`skeleton_phoenix` (controllers) and `skeleton_phoenix_live_view` are optional, but they
pair well with this library because they stop the pipeline when permission is denied.

## How it works

1. A **base module** (`AppWeb.Permission`) builds the shared context with `context/1`.
2. Each **permission module** defines `check/2`, and optionally `context/2`, `permit/2`
   and `preload_data`.
3. `Controller`, `LiveView` and `View` use the base module and call the permission module.

## Setting up your application

```elixir
# lib/app_web/permission.ex

defmodule AppWeb.Permission do
  @behaviour Skeleton.Permission

  defmacro __using__(_) do
    quote do
      use Skeleton.Permission
      import AppWeb.Permission
      alias App.Repo
    end
  end

  # Receives the `conn` (controller and view) or the `socket` (LiveView).
  # `params` only exists on the `conn`.
  def context(%Plug.Conn{} = conn) do
    %{current_user: conn.assigns[:current_user], params: conn.params}
  end

  def context(socket) do
    %{current_user: socket.assigns[:current_user]}
  end

  def current_user?(context, user), do: context.current_user.id == user.id

  def logged_in?(context), do: not is_nil(context.current_user)

  def is_admin?(context), do: context.current_user.admin
end
```

```elixir
# lib/app_web/controller.ex

defmodule AppWeb.Controller do
  @behaviour Skeleton.Phoenix.Controller

  defmacro __using__(_) do
    quote do
      use Skeleton.Phoenix.Controller, controller: AppWeb.Controller
      use Skeleton.Permission.Controller, permission: AppWeb.Permission
    end
  end

  def is_authenticated(conn), do: conn.assigns[:current_user]

  def fallback(conn), do: conn
end
```

```elixir
# lib/app_web/view.ex

defmodule AppWeb.View do
  defmacro __using__(_) do
    quote do
      use Skeleton.Permission.View, permission: AppWeb.Permission
    end
  end
end
```

```elixir
# In your LiveView

use Skeleton.Permission.LiveView, permission: AppWeb.Permission
```

## Creating a permission module

```elixir
defmodule AppWeb.UserPermission do
  use AppWeb.Permission

  # Specific data, merged over the base context.
  # Not called by views.
  def context(conn, _context) do
    %{user: conn.assigns[:user]}
  end

  # Checks

  def check(:can_update, context) do
    logged_in?(context) && current_user?(context, context.user)
  end

  # Permitted parameters

  def permit(:can_update, context) do
    if check(:can_update, context) && is_admin?(context) do
      context.params
    else
      unpermit(context.params, [:admin])
    end
  end
end
```

## Usage

### Controller

```elixir
def update(conn, _params) do
  conn
  |> check_permission(AppWeb.UserPermission, :can_update)
  |> permit_params(AppWeb.UserPermission, :can_update)
  |> resolve(fn conn ->
    # conn.params is already filtered
    conn
  end)
end
```

When denied, the `conn` gets status 401 and `halted: true`, without a response being sent.
Run the rest of the action inside `resolve/2`, as in the example.

### LiveView

```elixir
socket
|> check_permission(AppWeb.UserPermission, :can_update)
|> case do
  {:error, socket, :forbidden} -> {:noreply, socket}
  socket -> {:noreply, save(socket)}
end
```

### View

```elixir
check_permission(@conn, AppWeb.UserPermission, :can_update, user: user)
```

### Tests

```elixir
context = %{current_user: %User{id: 1}, user: %User{id: 1}}

assert Skeleton.Permission.Test.check_permission(context, AppWeb.UserPermission, :can_update)
```

## Best practices

* Make `check/2` always return `true` or `false`.
* Define a `check/2` clause and, if you use `permit_params`, a `permit/2` clause for each permission.
* After `permit_params`, read the parameters from `conn.params`.
* For nested parameters, such as `%{"user" => %{...}}`, apply `unpermit/2` to the submap.

## Permissions with preloading

`preload_data/2` is called before `check/2` in controllers and LiveViews.
`preload_data/3` is called by `preload_permissions` in views.

```elixir
defmodule AppWeb.UserPermission do
  use AppWeb.Permission
  import Ecto.Query
  alias App.User

  def context(conn, _context) do
    %{user: conn.assigns[:user]}
  end

  # Checks

  def check(:can_join, context) do
    logged_in?(context) && Enum.empty?(context.user.members)
  end

  # Preloading a single item

  def preload_data(context, permissions) do
    [user] = preload_data(context, permissions, [context.user])
    %{context | user: user}
  end

  # Preloading several items, with a single query

  def preload_data(%{current_user: nil}, _permissions, users), do: users

  def preload_data(context, permissions, users) do
    if include?(permissions, [:can_join]) do
      current_user_id = context.current_user.id
      ids = Enum.map(users, & &1.id)

      loaded =
        User
        |> where([u], u.id in ^ids)
        |> join(:left, [u], m in assoc(u, :members), on: m.user_id == ^current_user_id)
        |> preload([_u, m], members: m)
        |> Repo.all()
        |> Map.new(&{&1.id, &1})

      # Keeps the original order of the list
      Enum.map(users, &Map.fetch!(loaded, &1.id))
    else
      users
    end
  end
end
```

In the view:

```elixir
for user <- preload_permissions(@conn, @users, AppWeb.UserPermission, [:can_join]) do
  check_permission(@conn, AppWeb.UserPermission, :can_join, user: user)
end
```

## Claude skill

The library ships a skill in `skills/skeleton-permission-lib`, covering installation, usage and
troubleshooting. To use it in your application, copy it from the project root:

```sh
mkdir -p .claude/skills
cp -R deps/skeleton_permission/skills/skeleton-permission-lib .claude/skills/
```

Or create a symbolic link, which follows dependency updates:

```sh
mkdir -p .claude/skills
ln -s ../../deps/skeleton_permission/skills/skeleton-permission-lib .claude/skills/skeleton-permission-lib
```

The folder only exists in `deps` if the installed version already includes the skill (version
2.1.1 on Hex does not).

## Development

```sh
mix deps.get
mix test
mix docs
```
