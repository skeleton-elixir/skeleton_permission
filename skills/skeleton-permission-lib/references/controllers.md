[English](controllers.md) | [Português (Brasil)](controllers.pt-BR.md)

# Controllers and resolvers

## Setup

```elixir
# lib/app_web.ex
def controller do
  quote do
    use Phoenix.Controller
    use Skeleton.Permission.Controller, permission: AppWeb.Permission
    # ...
  end
end
```

The `context/2` in the example reads `conn.assigns[:project]`: load the resource in a
plug that runs before the action, filtering by the user's company.

## Safe form with `case`

The library marks the `conn` as halted, but it does not send the response or stop
the function. It is up to the action to decide what runs.

```elixir
def update(conn, _params) do
  conn
  |> check_permission(AppWeb.ProjectPermission, :can_update)
  |> permit_params(AppWeb.ProjectPermission, :can_update)
  |> case do
    %{halted: true} = conn ->
      send_resp(conn, conn.status, "")

    conn ->
      # Use conn.params: the second argument of the action holds the old values.
      json(conn, conn.params)
  end
end
```

Do not write `def update(conn, params)` and then use `params`: that variable predates
`permit_params`.

## With `skeleton_phoenix`

`resolve/2` calls the function only if the `conn` is not halted; otherwise it calls
the controller's `fallback`, which must send the response.

```elixir
conn
|> ensure_authenticated()
|> check_permission(AppWeb.ProjectPermission, :can_update)
|> permit_params(AppWeb.ProjectPermission, :can_update)
|> resolve(fn conn -> json(conn, conn.params) end)
```

## Adjusting the context in one call

```elixir
check_permission(conn, AppWeb.ProjectPermission, :can_show, fn conn, context ->
  Map.put(context, :project, conn.assigns[:other_project])
end)
```

`permit_params` does not accept this function: whatever `permit/2` needs must come from
`context/1` or `context/2`.

## Absinthe

There is no adapter. Build the context and call the permission module, comparing with
`true`:

```elixir
def update_project(_parent, %{id: id, input: input}, %{context: %{current_user: user}}) do
  project = App.Projects.get!(id)
  context = %{current_user: user, project: project}

  if Skeleton.Permission.Test.check_permission(context, AppWeb.ProjectPermission, :can_update) == true do
    App.Projects.update(project, Map.take(input, [:name, :description]))
  else
    {:error, :forbidden}
  end
end
```

`Skeleton.Permission.Test.check_permission/3` just runs `preload_data/2` and
`check/2`. If you would rather not use a `Test` module in production, call the two
functions directly.
