defmodule Skeleton.Permission.Controller do
  @moduledoc """
  Verificação de permissões em controllers (`Plug.Conn`).

      use Skeleton.Permission.Controller, permission: AppWeb.Permission

  A opção `:permission` é obrigatória e aponta para o módulo base, que
  implementa `c:Skeleton.Permission.context/1`.

  ## Funções geradas

    * `check_permission(conn, modulo_de_permissao, permissao)`
    * `check_permission(conn, modulo_de_permissao, permissao, fn conn, contexto -> contexto end)`
    * `permit_params(conn, modulo_de_permissao, permissao)`

  Se `conn` já estiver com `halted: true`, todas devolvem o `conn` sem alterá-lo.

  Quando a permissão é negada, o `conn` recebe o status **401** e é
  interrompido (`halt/1`), sem envio de resposta. Execute o restante da action
  somente se `conn.halted` for `false`, por exemplo com o `resolve/2` do
  `skeleton_phoenix`, que chama o `fallback` quando o `conn` está interrompido.

  ## Exemplo

      def update(conn, _params) do
        conn
        |> check_permission(AppWeb.UserPermission, :can_update)
        |> permit_params(AppWeb.UserPermission, :can_update)
        |> resolve(fn conn ->
          # conn.params contém o retorno de permit/2
        end)
      end

  A função opcional do quarto argumento ajusta o contexto apenas naquela
  verificação:

      check_permission(conn, AppWeb.UserPermission, :can_update, fn conn, context ->
        Map.put(context, :user, conn.assigns[:other_user])
      end)
  """

  import Plug.Conn

  # Callbacks

  defmacro __using__(opts) do
    alias Skeleton.Permission.Controller

    quote do
      @permission_module unquote(opts[:permission]) || raise("Permission required")

      def check_permission(%{halted: true} = conn, _, _, _), do: conn

      def check_permission(conn, permission, permission_name, ctx_fun) do
        Controller.do_check_permission(
          conn,
          @permission_module,
          permission,
          permission_name,
          ctx_fun
        )
      end

      def check_permission(%{halted: true} = conn, _, _), do: conn

      def check_permission(conn, permission, permission_name) do
        Controller.do_check_permission(
          conn,
          @permission_module,
          permission,
          permission_name,
          fn _, ctx ->
            ctx
          end
        )
      end

      # Permit params

      def permit_params(%{halted: true} = conn, _, _), do: conn

      def permit_params(conn, permission, permission_name) do
        Controller.do_permit_params(conn, @permission_module, permission, permission_name)
      end
    end
  end

  # Do check permission

  @doc """
  Implementação de `check_permission`; prefira a função gerada pelo `use`.

  Monta o contexto, chama `permission.preload_data(contexto, [permission_name])`
  e depois `permission.check(permission_name, contexto)`.
  """
  @spec do_check_permission(
          Plug.Conn.t(),
          module(),
          module(),
          term(),
          (Plug.Conn.t(), map() -> map())
        ) :: Plug.Conn.t()
  def do_check_permission(conn, permission_module, permission, permission_name, ctx_fun) do
    context =
      conn
      |> build_permission_context(permission_module, permission, ctx_fun)
      |> permission.preload_data([permission_name])

    if permission.check(permission_name, context) do
      conn
    else
      unauthorized(conn)
    end
  end

  # Do permit params

  @doc """
  Implementação de `permit_params`; prefira a função gerada pelo `use`.

  Substitui `conn.params` pelo retorno de `permission.permit/2`; use
  `conn.params` no restante da action.

  `preload_data/2` **não** é chamado aqui. Se `permit/2` reutiliza um `check/2`
  que depende de dados pré-carregados, carregue-os em `context/2`.
  """
  @spec do_permit_params(Plug.Conn.t(), module(), module(), term()) :: Plug.Conn.t()
  def do_permit_params(conn, permission_module, permission, permission_name) do
    context = build_permission_context(conn, permission_module, permission, fn _, ctx -> ctx end)
    permitted_params = permission.permit(permission_name, context)
    Map.put(conn, :params, permitted_params)
  end

  # Do build context

  @doc """
  Monta o contexto de uma verificação.

  Mescla o retorno de `permission_module.context(conn)` com o de
  `permission.context(conn, contexto_base)` (o segundo tem precedência) e passa
  o resultado por `ctx_fun`.
  """
  @spec build_permission_context(Plug.Conn.t(), module(), module(), (Plug.Conn.t(), map() ->
                                                                       map())) ::
          map()
  def build_permission_context(conn, permission_module, permission, ctx_fun) do
    default_context = permission_module.context(conn)
    permission_context = permission.context(conn, default_context)

    ctx_fun.(conn, Map.merge(default_context, permission_context))
  end

  # Return unauthorized

  @doc """
  Define o status 401 e interrompe o `conn`. É o usado quando `check_permission` nega.
  """
  @spec unauthorized(Plug.Conn.t()) :: Plug.Conn.t()
  def unauthorized(conn) do
    conn |> put_status(:unauthorized) |> halt()
  end

  @doc """
  Define o status 403 e interrompe o `conn`.

  Não é chamado internamente por este módulo.
  """
  @spec forbidden(Plug.Conn.t()) :: Plug.Conn.t()
  def forbidden(conn) do
    conn |> put_status(:forbidden) |> halt()
  end
end
