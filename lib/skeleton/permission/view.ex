defmodule Skeleton.Permission.View do
  @moduledoc """
  Verificação de permissões em views e templates.

      use Skeleton.Permission.View, permission: AppWeb.Permission

  A opção `:permission` é obrigatória e aponta para o módulo base.

  ## Funções geradas

    * `check_permission(conn, modulo_de_permissao, permissao)`
    * `check_permission(conn, modulo_de_permissao, permissao, contexto)` -
      `contexto` é um mapa ou uma lista de palavras-chave
    * `preload_permissions(conn, itens, modulo_de_permissao, permissao_ou_lista)`

  ## Diferenças em relação ao controller e ao LiveView

  Na view, o contexto é apenas o de `c:Skeleton.Permission.context/1` mesclado
  com o que for passado na chamada:

    * `context/2` do módulo de permissão **não** é chamado;
    * `check_permission` **não** chama `preload_data/2`.

  Portanto, passe explicitamente tudo que o `check/2` precisa, já carregado.

  ## Exemplo

  Para evitar consultas N+1 em listas, carregue os dados de todos os itens com
  `preload_permissions` e depois verifique cada um:

      <%= for user <- preload_permissions(@conn, @users, AppWeb.UserPermission, [:can_update]) do %>
        <%= if check_permission(@conn, AppWeb.UserPermission, :can_update, user: user) do %>
          Editar
        <% end %>
      <% end %>
  """
  defmacro __using__(opts) do
    alias Skeleton.Permission.View

    quote do
      @permission_module unquote(opts[:permission]) || raise("Permission required")

      def preload_permissions(conn, items, permission, permission_names)
          when is_list(permission_names) do
        View.preload_permissions(conn, items, @permission_module, permission, permission_names)
      end

      def preload_permissions(conn, items, permission, permission_name) do
        View.preload_permissions(conn, items, @permission_module, permission, [permission_name])
      end

      # Check permissions

      def check_permission(conn, permission, permission_name) do
        View.check_permission(conn, @permission_module, permission, permission_name, %{})
      end

      def check_permission(conn, permission, permission_name, context)
          when is_map(context) do
        View.check_permission(conn, @permission_module, permission, permission_name, context)
      end

      def check_permission(conn, permission, permission_name, context)
          when is_list(context) do
        View.check_permission(
          conn,
          @permission_module,
          permission,
          permission_name,
          Enum.into(context, %{})
        )
      end
    end
  end

  # Preload permissions

  @doc """
  Implementação de `preload_permissions`; prefira a função gerada pelo `use`.

  Chama `permission.preload_data(contexto, permission_names, items)` e devolve o
  resultado, que por padrão são os próprios itens.
  """
  @spec preload_permissions(term(), term(), module(), module(), list()) :: term()
  def preload_permissions(conn, items, permission_module, permission, permission_names) do
    context = permission_module.context(conn)
    permission.preload_data(context, permission_names, items)
  end

  # Check permission

  @doc """
  Implementação de `check_permission`; prefira a função gerada pelo `use`.

  Devolve exatamente o que `permission.check/2` devolver. As chaves de `context`
  têm precedência sobre as do contexto base.
  """
  @spec check_permission(term(), module(), module(), term(), map()) :: term()
  def check_permission(conn, permission_module, permission, permission_name, context) do
    context =
      conn
      |> permission_module.context()
      |> Map.merge(context)

    permission.check(permission_name, context)
  end
end
