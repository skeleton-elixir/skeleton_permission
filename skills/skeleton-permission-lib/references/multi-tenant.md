[English](multi-tenant.md) | [Português (Brasil)](multi-tenant.pt-BR.md)

# Multi-tenant patterns

The library knows nothing about companies: isolation is written in your rules.

## 1. A comparison that requires both sides

In the base module, as in `SKILL.md`:

```elixir
def same_company?(%{current_user: %{company_id: id}}, %{company_id: id})
    when not is_nil(id),
    do: true

def same_company?(_context, _resource), do: false
```

A missing user, a missing resource or a null `company_id` all result in `false`.

## 2. Roles

```elixir
defmodule AppWeb.InvoicePermission do
  use AppWeb.Permission

  def check(:can_show, context), do: member?(context)
  def check(:can_update, context), do: member?(context) and context.current_user.role == "admin"
  def check(_permission, _context), do: false

  defp member?(context), do: same_company?(context, context.invoice)
end
```

If there is a global role (support, platform administrator), handle it in its own
explicit function, granting only the necessary actions. Example of read-only
support:

```elixir
def check(:can_show, context), do: support?(context) or member?(context)

defp support?(context), do: match?(%{current_user: %{role: "support"}}, context)
```

## 3. Creation

There is no resource yet: check the user and set `company_id` on the server,
never from the parameters.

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

## 4. Already filtered lookup

Permissions and queries complement each other. Look up by the user's `company_id`:

```elixir
project = App.Repo.get_by!(App.Project, id: id, company_id: user.company_id)
```

Listings must be filtered in the query; `preload_permissions` does not remove items.
