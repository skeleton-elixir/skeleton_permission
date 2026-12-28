[English](liveview-views.md) | [Português (Brasil)](liveview-views.pt-BR.md)

# LiveView, views e pré-carregamento

## LiveView

```elixir
defmodule AppWeb.ProjectLive do
  use Phoenix.LiveView
  use Skeleton.Permission.LiveView, permission: AppWeb.Permission

  def mount(%{"id" => id}, _session, socket) do
    # current_user já atribuído por um on_mount de autenticação
    socket = assign(socket, :project, App.Projects.get!(id))

    case check_permission(socket, AppWeb.ProjectPermission, :can_show) do
      {:error, socket, _reason} -> {:ok, redirect(socket, to: "/")}
      socket -> {:ok, socket}
    end
  end

  def handle_event("delete", _params, socket) do
    case check_permission(socket, AppWeb.ProjectPermission, :can_update) do
      {:error, socket, _reason} ->
        {:noreply, put_flash(socket, :error, "Sem permissão")}

      socket ->
        App.Projects.delete(socket.assigns.project)
        {:noreply, push_navigate(socket, to: "/projects")}
    end
  end
end
```

Pontos de atenção:

- `context/1` recebe o socket: não há `conn` nem `params`. Passe o que faltar
  pela função do quarto argumento.
- `context/2` também recebe o socket. `origin.assigns[...]` funciona com os dois.
- Com o `skeleton_phoenix_live_view`, `ok/1`, `noreply/1` e `resolve/2` tratam a
  tupla de erro. Não coloque `check_permission` depois de um passo que devolva
  `{:skip, socket}`: essa tupla não é reconhecida.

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

Não inclua esse `use` em um módulo que já usa o adaptador de LiveView ou de
Controller: os três geram `check_permission` e o primeiro `use` vence.

Na view, `context/2` e `preload_data/2` **não** são chamados. Passe tudo que o
`check/2` lê, já carregado:

```heex
<%= if check_permission(@conn, AppWeb.ProjectPermission, :can_update, project: @project) do %>
  <a href={"/projects/#{@project.id}/edit"}>Editar</a>
<% end %>
```

## Pré-carregamento (evitando N+1)

```elixir
defmodule AppWeb.TeamPermission do
  use AppWeb.Permission
  import Ecto.Query

  def check(:can_join, context) do
    same_company?(context, context.team) and Enum.empty?(context.team.members)
  end

  def check(_permission, _context), do: false

  # Um item: controller, LiveView e testes
  def preload_data(context, permissions) do
    [team] = preload_data(context, permissions, [context.team])
    %{context | team: team}
  end

  # Vários itens, uma consulta: preload_permissions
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

`Repo.preload/3` mantém a ordem da lista. `preload_data/2` e `preload_data/3` são
funções diferentes: sobrescrever uma não altera a outra.

```heex
<%= for team <- preload_permissions(@conn, @teams, AppWeb.TeamPermission, [:can_join]) do %>
  <%= if check_permission(@conn, AppWeb.TeamPermission, :can_join, team: team) do %>
    Entrar em <%= team.name %>
  <% end %>
<% end %>
```
