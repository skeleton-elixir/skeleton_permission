# Sobre o Skeleton Permission

[English](README.md) | [Português (Brasil)](README.pt-BR.md)

O Skeleton Permission ajuda a controlar toda a parte de autorização do seu sistema,
seja via `Controller`, `Resolver (Absinthe)`, `View` ou `LiveView`.

Além da verificação padrão, ele fornece um mecanismo para pré-carregar dados, evitando
consultas N+1 quando é preciso verificar várias permissões para vários objetos em um laço.

Outra funcionalidade é a permissão por parâmetro, com a qual você filtra os parâmetros
aceitos no `Controller`.

Não há um adaptador específico para Absinthe: no resolver, monte o contexto e chame
`check/2` do módulo de permissão diretamente.

## Instalação

```elixir
# mix.exs

def deps do
  [
    # Versão publicada no Hex
    {:skeleton_permission, "~> 2.1"}

    # ou a versão da branch principal (veja o CHANGELOG para as diferenças)
    # {:skeleton_permission, github: "skeleton-elixir/skeleton_permission"}
  ]
end
```

O `skeleton_phoenix` (controllers) e o `skeleton_phoenix_live_view` são opcionais, mas
combinam com esta biblioteca porque interrompem o pipeline quando a permissão é negada.

## Como funciona

1. Um **módulo base** (`AppWeb.Permission`) monta o contexto comum com `context/1`.
2. Cada **módulo de permissão** define `check/2`, e opcionalmente `context/2`, `permit/2`
   e `preload_data`.
3. `Controller`, `LiveView` e `View` usam o módulo base e chamam o módulo de permissão.

## Configurando a aplicação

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

  # Recebe o `conn` (controller e view) ou o `socket` (LiveView).
  # `params` só existe no `conn`.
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
# No seu LiveView

use Skeleton.Permission.LiveView, permission: AppWeb.Permission
```

## Criando um módulo de permissão

```elixir
defmodule AppWeb.UserPermission do
  use AppWeb.Permission

  # Dados específicos, mesclados sobre o contexto base.
  # Não é chamado pelas views.
  def context(conn, _context) do
    %{user: conn.assigns[:user]}
  end

  # Verificações

  def check(:can_update, context) do
    logged_in?(context) && current_user?(context, context.user)
  end

  # Parâmetros permitidos

  def permit(:can_update, context) do
    if check(:can_update, context) && is_admin?(context) do
      context.params
    else
      unpermit(context.params, [:admin])
    end
  end
end
```

## Usando

### Controller

```elixir
def update(conn, _params) do
  conn
  |> check_permission(AppWeb.UserPermission, :can_update)
  |> permit_params(AppWeb.UserPermission, :can_update)
  |> resolve(fn conn ->
    # conn.params já filtrado
    conn
  end)
end
```

Quando negada, o `conn` recebe o status 401 e `halted: true`, sem envio de resposta.
Execute o restante da action dentro de `resolve/2`, como no exemplo.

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

### Testes

```elixir
context = %{current_user: %User{id: 1}, user: %User{id: 1}}

assert Skeleton.Permission.Test.check_permission(context, AppWeb.UserPermission, :can_update)
```

## Boas práticas

* Faça `check/2` devolver sempre `true` ou `false`.
* Defina uma cláusula de `check/2` e, se usar `permit_params`, de `permit/2` para cada permissão.
* Depois de `permit_params`, leia os parâmetros de `conn.params`.
* Em parâmetros aninhados, como `%{"user" => %{...}}`, aplique `unpermit/2` ao submapa.

## Permissões com pré-carregamento

`preload_data/2` é chamado antes de `check/2` no controller e no LiveView.
`preload_data/3` é chamado por `preload_permissions` nas views.

```elixir
defmodule AppWeb.UserPermission do
  use AppWeb.Permission
  import Ecto.Query
  alias App.User

  def context(conn, _context) do
    %{user: conn.assigns[:user]}
  end

  # Verificações

  def check(:can_join, context) do
    logged_in?(context) && Enum.empty?(context.user.members)
  end

  # Pré-carregamento de um item

  def preload_data(context, permissions) do
    [user] = preload_data(context, permissions, [context.user])
    %{context | user: user}
  end

  # Pré-carregamento de vários itens, com uma única consulta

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

      # Mantém a ordem original da lista
      Enum.map(users, &Map.fetch!(loaded, &1.id))
    else
      users
    end
  end
end
```

Na view:

```elixir
for user <- preload_permissions(@conn, @users, AppWeb.UserPermission, [:can_join]) do
  check_permission(@conn, AppWeb.UserPermission, :can_join, user: user)
end
```

## Skill para o Claude

A biblioteca traz uma skill em `skills/skeleton-permission-lib`, com instalação, uso e
solução de problemas. Para usá-la na sua aplicação, a partir da raiz do projeto, copie:

```sh
mkdir -p .claude/skills
cp -R deps/skeleton_permission/skills/skeleton-permission-lib .claude/skills/
```

Ou crie um link simbólico, que acompanha as atualizações da dependência:

```sh
mkdir -p .claude/skills
ln -s ../../deps/skeleton_permission/skills/skeleton-permission-lib .claude/skills/skeleton-permission-lib
```

A pasta só existe em `deps` se a versão instalada já incluir a skill (a versão 2.1.1
do Hex não inclui).

## Desenvolvimento

```sh
mix deps.get
mix test
mix docs
```
