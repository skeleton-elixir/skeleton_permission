[English](testing.md) | [Português (Brasil)](testing.pt-BR.md)

# Testes

## Regras, sem conn

`context/1` e `context/2` não são chamados: monte o mapa completo.

```elixir
defmodule AppWeb.ProjectPermissionTest do
  use ExUnit.Case, async: true

  alias AppWeb.ProjectPermission
  alias Skeleton.Permission.Test, as: PermissionTest

  defp context(role, user_company, project_company) do
    %{
      current_user: %{id: 1, role: role, company_id: user_company},
      project: %{id: 10, company_id: project_company}
    }
  end

  defp allowed?(context, permission) do
    PermissionTest.check_permission(context, ProjectPermission, permission)
  end

  test "admin da mesma empresa edita" do
    assert allowed?(context("admin", 1, 1), :can_update) == true
  end

  test "outra empresa não edita" do
    assert allowed?(context("admin", 1, 2), :can_update) == false
  end

  test "membro comum não edita" do
    assert allowed?(context("member", 1, 1), :can_update) == false
  end

  test "sem usuário" do
    context = %{current_user: nil, project: %{company_id: 1}}
    assert allowed?(context, :can_show) == false
  end

  test "permissão desconhecida é negada" do
    assert allowed?(context("admin", 1, 1), :unknown) == false
  end

  test "permit descarta campos fora da lista" do
    params = %{"id" => "10", "project" => %{"name" => "Novo", "company_id" => 2}}
    context = Map.put(context("admin", 1, 1), :params, params)

    assert ProjectPermission.permit(:can_update, context) ==
             %{"id" => "10", "project" => %{"name" => "Novo"}}
  end
end
```

Compare com `== true` e `== false` para garantir retornos booleanos.

## Integração

Teste também a action ou o LiveView, pois o erro costuma estar na ligação:
usuário sem permissão deve receber 401 (ou a tupla de erro) **e** o registro deve
permanecer inalterado.
