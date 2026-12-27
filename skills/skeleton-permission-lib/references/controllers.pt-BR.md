[English](controllers.md) | [Português (Brasil)](controllers.pt-BR.md)

# Controllers e resolvers

## Configuração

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

O `context/2` do exemplo lê `conn.assigns[:project]`: carregue o recurso em um plug
anterior à action, filtrando pela empresa do usuário.

## Forma segura com `case`

A biblioteca marca o `conn` como interrompido, mas não envia a resposta nem para
a função. Quem decide o que executar é a action.

```elixir
def update(conn, _params) do
  conn
  |> check_permission(AppWeb.ProjectPermission, :can_update)
  |> permit_params(AppWeb.ProjectPermission, :can_update)
  |> case do
    %{halted: true} = conn ->
      send_resp(conn, conn.status, "")

    conn ->
      # Use conn.params: o segundo argumento da action guarda os valores antigos.
      json(conn, conn.params)
  end
end
```

Não escreva `def update(conn, params)` para depois usar `params`: essa variável é
anterior a `permit_params`.

## Com `skeleton_phoenix`

O `resolve/2` chama a função somente se o `conn` não estiver interrompido; caso
contrário chama o `fallback` do controller, que deve enviar a resposta.

```elixir
conn
|> ensure_authenticated()
|> check_permission(AppWeb.ProjectPermission, :can_update)
|> permit_params(AppWeb.ProjectPermission, :can_update)
|> resolve(fn conn -> json(conn, conn.params) end)
```

## Ajustando o contexto em uma chamada

```elixir
check_permission(conn, AppWeb.ProjectPermission, :can_show, fn conn, context ->
  Map.put(context, :project, conn.assigns[:other_project])
end)
```

`permit_params` não aceita essa função: o que `permit/2` precisar deve vir de
`context/1` ou `context/2`.

## Absinthe

Não há adaptador. Monte o contexto e chame o módulo de permissão, comparando com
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

`Skeleton.Permission.Test.check_permission/3` apenas executa `preload_data/2` e
`check/2`. Se preferir não usar um módulo `Test` em produção, chame as duas
funções diretamente.
