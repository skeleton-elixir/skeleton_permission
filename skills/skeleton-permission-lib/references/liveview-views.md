[English](liveview-views.md) | [Português (Brasil)](liveview-views.pt-BR.md)

# LiveView, views and preloading

## LiveView

```elixir
defmodule AppWeb.ProjectLive do
  use Phoenix.LiveView
  use Skeleton.Permission.LiveView, permission: AppWeb.Permission

  def mount(%{"id" => id}, _session, socket) do
    # current_user already assigned by an authentication on_mount
    socket = assign(socket, :project, App.Projects.get!(id))

    case check_permission(socket, AppWeb.ProjectPermission, :can_show) do
      {:error, socket, _reason} -> {:ok, redirect(socket, to: "/")}
      socket -> {:ok, socket}
    end
  end

  def handle_event("delete", _params, socket) do
    case check_permission(socket, AppWeb.ProjectPermission, :can_update) do
      {:error, socket, _reason} ->
        {:noreply, put_flash(socket, :error, "Not allowed")}

      socket ->
        App.Projects.delete(socket.assigns.project)
        {:noreply, push_navigate(socket, to: "/projects")}
    end
  end
end
```

Things to watch out for:

- `context/1` receives the socket: there is no `conn` or `params`. Pass whatever is missing
  through the function given as fourth argument.
- `context/2` also receives the socket. `origin.assigns[...]` works with both.
- With `skeleton_phoenix_live_view`, `ok/1`, `noreply/1` and `resolve/2` handle the
  error tuple. Do not put `check_permission` after a step that returns
  `{:skip, socket}`: that tuple is not recognized.

```elixir
socket
|> check_permission(AppWeb.ProjectPermission, :can_update, fn _socket, context ->
  Map.put(context, :params, params)
end)
|> resolve(fn socket -> save(socket) end)
|> noreply()
```

## Views

```elixir
def view_helpers do
  quote do
    use Skeleton.Permission.View, permission: AppWeb.Permission
  end
end
```

Do not add this `use` to a module that already uses the LiveView or Controller
adapter: all three generate `check_permission` and the first `use` wins.

In views, `context/2` and `preload_data/2` are **not** called. Pass everything that
`check/2` reads, already loaded:

```heex
<%= if check_permission(@conn, AppWeb.ProjectPermission, :can_update, project: @project) do %>
  <a href={"/projects/#{@project.id}/edit"}>Edit</a>
<% end %>
```

## Preloading (avoiding N+1)

```elixir
defmodule AppWeb.TeamPermission do
  use AppWeb.Permission
  import Ecto.Query

  def check(:can_join, context) do
    same_company?(context, context.team) and Enum.empty?(context.team.members)
  end

  def check(_permission, _context), do: false

  # One item: controller, LiveView and tests
  def preload_data(context, permissions) do
    [team] = preload_data(context, permissions, [context.team])
    %{context | team: team}
  end

  # Several items, one query: preload_permissions
  def preload_data(%{current_user: nil}, _permissions, teams), do: teams

  def preload_data(context, permissions, teams) do
    if include?(permissions, [:can_join]) do
      user_id = context.current_user.id
      members = where(App.Member, [m], m.user_id == ^user_id)
      App.Repo.preload(teams, [members: members], force: true)
    else
      teams
    end
  end
end
```

`Repo.preload/3` keeps the list order. `preload_data/2` and `preload_data/3` are
different functions: overriding one does not change the other.

```heex
<%= for team <- preload_permissions(@conn, @teams, AppWeb.TeamPermission, [:can_join]) do %>
  <%= if check_permission(@conn, AppWeb.TeamPermission, :can_join, team: team) do %>
    Join <%= team.name %>
  <% end %>
<% end %>
```
