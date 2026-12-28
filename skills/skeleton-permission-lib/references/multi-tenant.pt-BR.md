[English](multi-tenant.md) | [Português (Brasil)](multi-tenant.pt-BR.md)

# Padrões multi-tenant

A biblioteca não conhece empresas: o isolamento é escrito nas suas regras.

## 1. Comparação que exige os dois lados

No módulo base, como em `SKILL.md`:

```elixir
def same_company?(%{current_user: %{company_id: id}}, %{company_id: id})
    when not is_nil(id),
    do: true

def same_company?(_context, _resource), do: false
```

Usuário ausente, recurso ausente ou `company_id` nulo resultam em `false`.

## 2. Papéis

```elixir
defmodule AppWeb.InvoicePermission do
  use AppWeb.Permission

  def check(:can_show, context), do: member?(context)
  def check(:can_update, context), do: member?(context) and context.current_user.role == "admin"
  def check(_permission, _context), do: false

  defp member?(context), do: same_company?(context, context.invoice)
end
```

Se houver um papel global (suporte, administrador da plataforma), trate-o em uma
função própria e explícita, concedendo apenas as ações necessárias. Exemplo de
suporte somente leitura:

```elixir
def check(:can_show, context), do: support?(context) or member?(context)

defp support?(context), do: match?(%{current_user: %{role: "support"}}, context)
```

## 3. Criação

Não existe recurso ainda: verifique o usuário e defina `company_id` no servidor,
nunca a partir dos parâmetros.

```elixir
def permit(:can_create, context) do
  attrs =
    context.params
    |> Map.get("invoice", %{})
    |> Map.take(["amount", "due_on"])
    |> Map.put("company_id", context.current_user.company_id)

  %{"invoice" => attrs}
end
```

## 4. Busca já filtrada

Permissão e consulta se complementam. Busque pelo `company_id` do usuário:

```elixir
project = App.Repo.get_by!(App.Project, id: id, company_id: user.company_id)
```

Listagens devem ser filtradas na consulta; `preload_permissions` não remove itens.
