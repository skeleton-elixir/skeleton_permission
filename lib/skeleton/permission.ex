defmodule Skeleton.Permission do
  @moduledoc """
  Base dos módulos de permissão.

  A autorização é organizada em dois níveis:

    1. **Módulo base** da aplicação (ex.: `AppWeb.Permission`): implementa o
       callback `c:context/1`, que monta o contexto comum a todas as
       permissões (usuário atual, parâmetros etc.), e pode definir funções
       auxiliares como `logged_in?/1`.
    2. **Módulos de permissão** por recurso (ex.: `AppWeb.UserPermission`):
       fazem `use` deste módulo (normalmente por meio do `use` do módulo base)
       e definem as regras.

  ## Funções injetadas por `use Skeleton.Permission`

  Todas podem ser sobrescritas:

  | Função | Padrão | Para que serve |
  | --- | --- | --- |
  | `context(origem, contexto_base)` | `%{}` | Acrescenta dados ao contexto. O retorno é mesclado sobre o contexto base. |
  | `check(permissao, contexto)` | `false` | Diz se a permissão é concedida. |
  | `permit(permissao, contexto)` | o próprio `contexto` | Devolve os parâmetros permitidos. |
  | `preload_data(contexto, permissoes)` | o próprio `contexto` | Carrega dados antes de um `check`. |
  | `preload_data(contexto, permissoes, itens)` | os próprios `itens` | Carrega dados de uma lista de itens de uma só vez. |

  `use Skeleton.Permission` também importa `unpermit/2` e `include?/2`.

  ## Boas práticas

    * Faça `check/2` devolver sempre `true` ou `false`.
    * Defina uma cláusula de `check/2` para cada permissão verificada. Ao
      definir a primeira, o padrão deixa de valer.
    * Defina uma cláusula de `permit/2` para cada permissão usada em
      `permit_params`.

  ## Exemplo

      defmodule AppWeb.UserPermission do
        use Skeleton.Permission

        def check(:can_update, context) do
          context.current_user != nil && context.current_user.id == context.user.id
        end

        def permit(:can_update, context) do
          unpermit(context.params, [:admin])
        end
      end

  ## Onde usar

    * `Skeleton.Permission.Controller` - controllers (`Plug.Conn`)
    * `Skeleton.Permission.LiveView` - LiveViews
    * `Skeleton.Permission.View` - views e templates
    * `Skeleton.Permission.Test` - testes
  """

  @doc """
  Monta o contexto base das permissões.

  Implementado pelo módulo base da aplicação. Recebe a origem da requisição
  (`Plug.Conn` no controller e na view, socket no LiveView) e devolve um mapa.

      @behaviour Skeleton.Permission

      def context(conn) do
        %{current_user: conn.assigns[:current_user], params: conn.params}
      end
  """
  @callback context(any()) :: map()

  defmacro __using__(_opts) do
    quote do
      import Skeleton.Permission

      def context(_, _), do: %{}

      def preload_data(context, _), do: context

      def preload_data(_, _, items), do: items

      def check(_, _), do: false

      def permit(_, context), do: context

      defoverridable context: 2, check: 2, permit: 2, preload_data: 2, preload_data: 3
    end
  end

  @doc """
  Remove de `params` as chaves listadas em `unpermitted`.

  Cada chave é removida tanto na forma de string quanto na de átomo, então a
  lista pode usar qualquer uma das duas. A função atua sobre as chaves do mapa
  recebido; em parâmetros aninhados, como `%{"user" => %{...}}`, aplique-a ao
  submapa.

  Use somente listas definidas no código, pois cada nome é convertido em átomo.

  ## Exemplos

      iex> Skeleton.Permission.unpermit(%{"name" => "Ana", "admin" => true}, [:admin])
      %{"name" => "Ana"}

      iex> Skeleton.Permission.unpermit(%{name: "Ana", admin: true}, ["admin"])
      %{name: "Ana"}
  """
  @spec unpermit(map(), [atom() | String.t()]) :: map()
  def unpermit(params, unpermitted) do
    # Normaliza para string e depois remove as duas formas de cada chave.
    string_params = Enum.map(unpermitted, &to_string/1)

    params
    |> Map.drop(string_params)
    |> Map.drop(Enum.map(string_params, &String.to_atom/1))
  end

  @doc """
  Diz se **ao menos um** elemento de `b` está em `a`.

  Útil em `preload_data` para carregar uma associação somente quando alguma
  permissão que depende dela foi pedida.

  ## Exemplos

      iex> Skeleton.Permission.include?([:can_update, :can_join], [:can_join, :can_leave])
      true

      iex> Skeleton.Permission.include?([:can_update], [:can_join])
      false

      iex> Skeleton.Permission.include?([:can_update], [])
      false
  """
  @spec include?(list(), list()) :: boolean()
  def include?(a, b) do
    # `--` associa à direita: `a -- (a -- b)` é a interseção entre `a` e `b`.
    length(a -- (a -- b)) > 0
  end
end
