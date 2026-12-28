[English](api.md) | [Português (Brasil)](api.pt-BR.md)

# Full API

## Skeleton.Permission

### `use Skeleton.Permission`

No options. Imports `unpermit/2` and `include?/2` and injects functions that can be
overridden:

| Function | Default | Note |
| --- | --- | --- |
| `context(source, base_context)` | `%{}` | Merged over the base context; equal keys are replaced. |
| `check(permission, context)` | `false` | Once you define a clause, the default no longer exists. |
| `permit(permission, context)` | the given context | Always define your own to use `permit_params`. |
| `preload_data(context, permissions)` | the context | Called before `check/2` in controllers, LiveViews and tests. |
| `preload_data(context, permissions, items)` | the items | Called by `preload_permissions`. |

### `context/1` callback

`@callback context(any()) :: map()`. Implemented by the base module, which declares
`@behaviour Skeleton.Permission`.

### `unpermit(params, keys)`

`unpermit(map(), [atom() | String.t()]) :: map()`. Removes each key in its string
and atom forms, on the keys of the given map. For nested parameters,
apply it to the submap. Use fixed lists in code. For authorization, prefer
`Map.take/2`.

```elixir
Skeleton.Permission.unpermit(%{"name" => "Ana", "role" => "admin"}, [:role])
#=> %{"name" => "Ana"}
```

### `include?(a, b)`

`include?(list(), list()) :: boolean()`. `true` if **at least one** item of `b`
is in `a`.

```elixir
Skeleton.Permission.include?([:can_show], [:can_show, :can_update]) #=> true
```

## Skeleton.Permission.Controller

`use Skeleton.Permission.Controller, permission: BaseModule`. The `:permission`
option is required; without it compilation fails with `Permission required`.

Generated functions:

| Function | Returns |
| --- | --- |
| `check_permission(conn, module, permission)` | `conn`; if denied, status 401 and `halted: true` |
| `check_permission(conn, module, permission, fn conn, context -> context end)` | same |
| `permit_params(conn, module, permission)` | `conn` with `params` replaced by the result of `permit/2` |

With `conn.halted`, all of them return the `conn` without doing anything. `permit_params`
does not check the permission or call `preload_data`: call `check_permission` first.

Public functions of the module (used by the generated ones):

- `do_check_permission(conn, base_module, module, permission, ctx_fun)`
- `do_permit_params(conn, base_module, module, permission)`
- `build_permission_context(conn, base_module, module, ctx_fun)`
- `unauthorized(conn)`: status 401 and `halt`
- `forbidden(conn)`: status 403 and `halt`; the library does not call it

## Skeleton.Permission.LiveView

`use Skeleton.Permission.LiveView, permission: BaseModule` (required).

| Function | Returns |
| --- | --- |
| `check_permission(socket, module, permission)` | the socket, or `{:error, socket, :forbidden}` |
| `check_permission(socket, module, permission, fn socket, context -> context end)` | same |

If it receives `{:error, socket, reason}`, it passes the tuple along. There is no `permit_params`.

Public functions:

- `do_check_permission(socket, base_module, module, permission, ctx_fun)`
- `build_permission_context(socket, base_module, module, ctx_fun)`
- `forbidden(socket)`: `{:error, socket, :forbidden}`

## Skeleton.Permission.View

`use Skeleton.Permission.View, permission: BaseModule` (required).

| Function | Returns |
| --- | --- |
| `check_permission(conn, module, permission)` | the result of `check/2` |
| `check_permission(conn, module, permission, context)` | same; `context` is a map or keyword list |
| `preload_permissions(conn, items, module, permission_or_list)` | the result of `preload_data/3` |

Public functions:

- `check_permission(conn, base_module, module, permission, context)`
- `preload_permissions(conn, items, base_module, module, permissions)`

## Skeleton.Permission.Test

- `check_permission(context, module, permission)`: calls `preload_data/2` and
  `check/2`. Does not call `context/1` or `context/2`.
