defmodule Skeleton.Permission.Test do
  @moduledoc """
  Helper to test permission modules without a `conn` or a socket.
  """

  @doc """
  Runs `preload_data/2` and then `check/2` on a hand-built context.

  Neither `c:Skeleton.Permission.context/1` nor `context/2` is called.

      context = %{current_user: %{id: 1}, user: %{id: 1}}

      assert Skeleton.Permission.Test.check_permission(context, AppWeb.UserPermission, :can_update)
  """
  @spec check_permission(map(), module(), term()) :: term()
  def check_permission(context, permission, permission_name) do
    context = permission.preload_data(context, [permission_name])
    permission.check(permission_name, context)
  end
end
