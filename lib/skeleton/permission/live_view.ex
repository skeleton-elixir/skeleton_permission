defmodule Skeleton.Permission.LiveView do
  @moduledoc """
  Verificação de permissões em LiveViews.

      use Skeleton.Permission.LiveView, permission: AppWeb.Permission

  A opção `:permission` é obrigatória e aponta para o módulo base, que
  implementa `c:Skeleton.Permission.context/1` recebendo o socket.

  ## Funções geradas

    * `check_permission(socket, modulo_de_permissao, permissao)`
    * `check_permission(socket, modulo_de_permissao, permissao, fn socket, contexto -> contexto end)`

  Se a permissão é concedida, o próprio socket é devolvido. Se é negada, o
  retorno é `{:error, socket, :forbidden}`, e as próximas chamadas de
  `check_permission` repassam essa tupla sem verificar nada.

  Trate a tupla antes de executar qualquer efeito, por exemplo com as funções
  `resolve`, `ok` e `noreply` do `skeleton_phoenix_live_view`.

  Somente `{:error, socket, motivo}` é repassado; outras tuplas, como
  `{:skip, socket}`, não são reconhecidas.

  Não há `permit_params` para LiveView.

  ## Exemplo

      def handle_event("delete", _params, socket) do
        socket
        |> check_permission(AppWeb.UserPermission, :can_delete)
        |> case do
          {:error, socket, :forbidden} -> {:noreply, put_flash(socket, :error, "Sem permissão")}
          socket -> {:noreply, delete_user(socket)}
        end
      end
  """

  # Callbacks

  defmacro __using__(opts) do
    alias Skeleton.Permission.LiveView

    quote do
      @permission_module unquote(opts[:permission]) || raise("Permission required")

      def check_permission({:error, socket, error}, _, _, _), do: {:error, socket, error}

      def check_permission(socket, permission, permission_name, ctx_fun) do
        LiveView.do_check_permission(
          socket,
          @permission_module,
          permission,
          permission_name,
          ctx_fun
        )
      end

      def check_permission({:error, socket, error}, _, _), do: {:error, socket, error}

      def check_permission(socket, permission, permission_name) do
        LiveView.do_check_permission(
          socket,
          @permission_module,
          permission,
          permission_name,
          fn _, ctx ->
            ctx
          end
        )
      end
    end
  end

  # Do check permission

  @doc """
  Implementação de `check_permission`; prefira a função gerada pelo `use`.

  Monta o contexto, chama `permission.preload_data(contexto, [permission_name])`
  e depois `permission.check(permission_name, contexto)`.
  """
  @spec do_check_permission(term(), module(), module(), term(), (term(), map() -> map())) ::
          term()
  def do_check_permission(socket, permission_module, permission, permission_name, ctx_fun) do
    context =
      socket
      |> build_permission_context(permission_module, permission, ctx_fun)
      |> permission.preload_data([permission_name])

    if permission.check(permission_name, context) do
      socket
    else
      forbidden(socket)
    end
  end

  # Do build context

  @doc """
  Monta o contexto de uma verificação.

  Mescla o retorno de `permission_module.context(socket)` com o de
  `permission.context(socket, contexto_base)` (o segundo tem precedência) e
  passa o resultado por `ctx_fun`.
  """
  @spec build_permission_context(term(), module(), module(), (term(), map() -> map())) :: map()
  def build_permission_context(socket, permission_module, permission, ctx_fun) do
    default_context = permission_module.context(socket)
    permission_context = permission.context(socket, default_context)

    ctx_fun.(socket, Map.merge(default_context, permission_context))
  end

  # Permissão negada

  @doc """
  Devolve a tupla de permissão negada: `{:error, socket, :forbidden}`.
  """
  @spec forbidden(socket) :: {:error, socket, :forbidden} when socket: term()
  def forbidden(socket) do
    {:error, socket, :forbidden}
  end
end
