---
name: skeleton-permission-lib
description: Como instalar, configurar e usar a biblioteca Elixir skeleton_permission (Skeleton.Permission). Use ao criar ou revisar módulos de permissão, proteger controllers, LiveViews, views ou resolvers Absinthe, filtrar parâmetros com permit_params/unpermit, pré-carregar dados para evitar N+1, isolar dados por empresa (multi-tenant), testar permissões ou depurar erros como "Permission required", FunctionClauseError em check/2, KeyError no contexto ou respostas 401. Acione também quando o código contiver `use Skeleton.Permission`, `check_permission`, `permit_params` ou `preload_permissions`.
---

[English](SKILL.md) | [Português (Brasil)](SKILL.pt-BR.md)

# Skeleton Permission

Biblioteca de autorização para aplicações Elixir com Plug/Phoenix. Não usa banco,
processos nem `config`: são macros e funções.

## Conceitos

| Peça | Papel |
| --- | --- |
| Módulo base (`AppWeb.Permission`) | Implementa `context/1` e funções auxiliares. |
| Módulo de permissão (`AppWeb.ProjectPermission`) | Regras de um recurso: `check/2`, `permit/2`, `context/2`, `preload_data`. |
| Adaptador | `Skeleton.Permission.Controller`, `.LiveView` ou `.View`, ligado ao módulo base. |

Fluxo de `check_permission` no controller e no LiveView:

1. `AppWeb.Permission.context(origem)` monta o contexto base.
2. `Modulo.context(origem, base)` é mesclado por cima.
3. A função opcional do quarto argumento ajusta o contexto.
4. `Modulo.preload_data(contexto, [permissao])`.
5. `Modulo.check(permissao, contexto)`.

A view faz apenas o passo 1, mescla o contexto informado na chamada e faz o passo 5.

## Instalação

### 1. Dependência

```elixir
# mix.exs
defp deps do
  [
    # Hex
    {:skeleton_permission, "~> 2.1"}
    # ou a branch principal:
    # {:skeleton_permission, github: "skeleton-elixir/skeleton_permission"}
  ]
end
```

```sh
mix deps.get
```

A dependência `plug_cowboy ~> 2.0` vem junto. O `phoenix_live_view` não vem: a
aplicação precisa tê-lo para usar LiveView.

Na versão 2.1.1 do Hex, o LiveView nega com `{:error, socket, :unauthorized}`;
na branch principal, com `{:error, socket, :forbidden}`. Para funcionar nas duas,
case com `{:error, socket, _motivo}`.

### 2. Módulo base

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

  # Controller e view recebem o conn; o LiveView recebe o socket.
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

### 3. Módulo de permissão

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

  # Negar por padrão: mantenha esta cláusula por último.
  def check(_permission, _context), do: false

  # Lista de permitidos: só passa o que está escrito aqui.
  def permit(:can_update, context) do
    attrs = Map.take(context.params["project"] || %{}, @editable_fields)

    context.params
    |> Map.take(["id"])
    |> Map.put("project", attrs)
  end
end
```

### 4. Ligar os adaptadores

Cada módulo usa **um** adaptador. Veja `references/controllers.pt-BR.md` e
`references/liveview-views.pt-BR.md`.

```elixir
use Skeleton.Permission.Controller, permission: AppWeb.Permission
use Skeleton.Permission.LiveView, permission: AppWeb.Permission
use Skeleton.Permission.View, permission: AppWeb.Permission
```

## Regras de ouro

1. `check/2` devolve sempre `true` ou `false`. Prefira `and`, `or` e `not`, que
   exigem booleanos, a `&&`, `||` e `!`.
2. Termine cada módulo com `def check(_, _), do: false`.
3. No controller, só execute a ação se `conn.halted` for `false`.
4. No LiveView, trate `{:error, socket, _}` antes de qualquer efeito, no `mount`
   e em **cada** `handle_event`.
5. Em `permit/2`, liste o que é permitido (`Map.take`) em vez do que é proibido.
6. Depois de `permit_params`, leia de `conn.params`.
7. Esconder um botão na view não protege a ação: verifique de novo no servidor.

## Referências

| Arquivo | Conteúdo |
| --- | --- |
| `references/api.pt-BR.md` | Todas as funções, macros, opções e callbacks |
| `references/controllers.pt-BR.md` | Configuração e exemplos de controller e Absinthe |
| `references/liveview-views.pt-BR.md` | LiveView, views e pré-carregamento |
| `references/multi-tenant.pt-BR.md` | Padrões de isolamento por empresa |
| `references/testing.pt-BR.md` | Como testar |
| `references/troubleshooting.pt-BR.md` | Erros comuns e soluções |
