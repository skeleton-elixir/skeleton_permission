---
name: skeleton-permission-lib
description: How to install, configure and use the skeleton_permission Elixir library (Skeleton.Permission). Use when creating or reviewing permission modules, protecting controllers, LiveViews, views or Absinthe resolvers, filtering parameters with permit_params/unpermit, preloading data to avoid N+1, isolating data by company (multi-tenant), testing permissions or debugging errors such as "Permission required", FunctionClauseError in check/2, KeyError in the context or 401 responses. Also use when the code contains `use Skeleton.Permission`, `check_permission`, `permit_params` or `preload_permissions`.
---

[English](SKILL.md) | [Português (Brasil)](SKILL.pt-BR.md)

# Skeleton Permission

Authorization library for Elixir applications with Plug/Phoenix. It uses no database,
processes or `config`: just macros and functions.

## Concepts

| Piece | Role |
| --- | --- |
| Base module (`AppWeb.Permission`) | Implements `context/1` and helper functions. |
| Permission module (`AppWeb.ProjectPermission`) | Rules for one resource: `check/2`, `permit/2`, `context/2`, `preload_data`. |
| Adapter | `Skeleton.Permission.Controller`, `.LiveView` or `.View`, wired to the base module. |

`check_permission` flow in controllers and LiveViews:

1. `AppWeb.Permission.context(source)` builds the base context.
2. `Module.context(source, base)` is merged on top.
3. The optional function given as fourth argument adjusts the context.
4. `Module.preload_data(context, [permission])`.
5. `Module.check(permission, context)`.

Views only do step 1, merge the context given in the call and do step 5.

## Installation

### 1. Dependency

```elixir
# mix.exs
defp deps do
  [
    # Hex
    {:skeleton_permission, "~> 2.1"}
    # or the main branch:
    # {:skeleton_permission, github: "skeleton-elixir/skeleton_permission"}
  ]
end
```

```sh
mix deps.get
```

The `plug_cowboy ~> 2.0` dependency comes along. `phoenix_live_view` does not: your
application needs to have it in order to use LiveView.

In version 2.1.1 on Hex, LiveView denies with `{:error, socket, :unauthorized}`;
on the main branch, with `{:error, socket, :forbidden}`. To work with both,
match on `{:error, socket, _reason}`.

### 2. Base module

```elixir
# lib/app_web/permission.ex
defmodule AppWeb.Permission do
  @behaviour Skeleton.Permission

  defmacro __using__(_) do
    quote do
      use Skeleton.Permission
      import AppWeb.Permission
    end
  end

  # Controllers and views receive the conn; LiveView receives the socket.
  @impl true
  def context(%Plug.Conn{} = conn) do
    %{current_user: conn.assigns[:current_user], params: conn.params}
  end

  def context(socket) do
    %{current_user: socket.assigns[:current_user]}
  end

  def logged_in?(context), do: not is_nil(context.current_user)

  def admin?(context), do: logged_in?(context) and context.current_user.role == "admin"

  def same_company?(%{current_user: %{company_id: id}}, %{company_id: id})
      when not is_nil(id),
      do: true

  def same_company?(_context, _resource), do: false
end
```

### 3. Permission module

```elixir
# lib/app_web/permissions/project_permission.ex
defmodule AppWeb.ProjectPermission do
  use AppWeb.Permission

  @editable_fields ["name", "description"]

  def context(origin, _base) do
    %{project: origin.assigns[:project]}
  end

  def check(:can_show, context), do: same_company?(context, context.project)

  def check(:can_update, context) do
    same_company?(context, context.project) and admin?(context)
  end

  # Deny by default: keep this clause last.
  def check(_permission, _context), do: false

  # Allow list: only what is written here gets through.
  def permit(:can_update, context) do
    attrs = Map.take(context.params["project"] || %{}, @editable_fields)

    context.params
    |> Map.take(["id"])
    |> Map.put("project", attrs)
  end
end
```

### 4. Wire up the adapters

Each module uses **one** adapter. See `references/controllers.md` and
`references/liveview-views.md`.

```elixir
use Skeleton.Permission.Controller, permission: AppWeb.Permission
use Skeleton.Permission.LiveView, permission: AppWeb.Permission
use Skeleton.Permission.View, permission: AppWeb.Permission
```

## Golden rules

1. `check/2` always returns `true` or `false`. Prefer `and`, `or` and `not`, which
   require booleans, over `&&`, `||` and `!`.
2. End every module with `def check(_, _), do: false`.
3. In controllers, only run the action if `conn.halted` is `false`.
4. In LiveView, handle `{:error, socket, _}` before any side effect, in `mount`
   and in **every** `handle_event`.
5. In `permit/2`, list what is allowed (`Map.take`) rather than what is forbidden.
6. After `permit_params`, read from `conn.params`.
7. Hiding a button in the view does not protect the action: check again on the server.

## References

| File | Contents |
| --- | --- |
| `references/api.md` | All functions, macros, options and callbacks |
| `references/controllers.md` | Controller and Absinthe setup and examples |
| `references/liveview-views.md` | LiveView, views and preloading |
| `references/multi-tenant.md` | Patterns for isolation by company |
| `references/testing.md` | How to test |
| `references/troubleshooting.md` | Common errors and fixes |
