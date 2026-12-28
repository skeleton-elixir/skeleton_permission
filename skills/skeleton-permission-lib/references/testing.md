[English](testing.md) | [Português (Brasil)](testing.pt-BR.md)

# Tests

## Rules, without a conn

`context/1` and `context/2` are not called: build the whole map.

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

  test "admin of the same company can update" do
    assert allowed?(context("admin", 1, 1), :can_update) == true
  end

  test "another company cannot update" do
    assert allowed?(context("admin", 1, 2), :can_update) == false
  end

  test "regular member cannot update" do
    assert allowed?(context("member", 1, 1), :can_update) == false
  end

  test "without a user" do
    context = %{current_user: nil, project: %{company_id: 1}}
    assert allowed?(context, :can_show) == false
  end

  test "unknown permission is denied" do
    assert allowed?(context("admin", 1, 1), :unknown) == false
  end

  test "permit drops fields outside the list" do
    params = %{"id" => "10", "project" => %{"name" => "New", "company_id" => 2}}
    context = Map.put(context("admin", 1, 1), :params, params)

    assert ProjectPermission.permit(:can_update, context) ==
             %{"id" => "10", "project" => %{"name" => "New"}}
  end
end
```

Compare with `== true` and `== false` to guarantee boolean results.

## Integration

Also test the action or the LiveView, since the mistake is usually in the wiring:
a user without permission must get 401 (or the error tuple) **and** the record must
remain unchanged.
