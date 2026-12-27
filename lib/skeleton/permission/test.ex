defmodule Skeleton.Permission.Test do
  @moduledoc """
  Auxiliar para testar módulos de permissão sem `conn` nem socket.
  """

  @doc """
  Executa `preload_data/2` e depois `check/2` sobre um contexto montado à mão.

  Nem `c:Skeleton.Permission.context/1` nem `context/2` são chamados.

      context = %{current_user: %{id: 1}, user: %{id: 1}}

      assert Skeleton.Permission.Test.check_permission(context, AppWeb.UserPermission, :can_update)
  """
  @spec check_permission(map(), module(), term()) :: term()
  def check_permission(context, permission, permission_name) do
    context = permission.preload_data(context, [permission_name])
    permission.check(permission_name, context)
  end
end
