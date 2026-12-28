[English](api.md) | [Português (Brasil)](api.pt-BR.md)

# API completa

## Skeleton.Permission

### `use Skeleton.Permission`

Sem opções. Importa `unpermit/2` e `include?/2` e injeta funções que podem ser
sobrescritas:

| Função | Padrão | Observação |
| --- | --- | --- |
| `context(origem, contexto_base)` | `%{}` | Mesclado sobre o contexto base; chaves iguais são substituídas. |
| `check(permissao, contexto)` | `false` | Ao definir uma cláusula, o padrão deixa de existir. |
| `permit(permissao, contexto)` | o contexto recebido | Sempre defina a sua para usar `permit_params`. |
| `preload_data(contexto, permissoes)` | o contexto | Chamado antes de `check/2` no controller, LiveView e teste. |
| `preload_data(contexto, permissoes, itens)` | os itens | Chamado por `preload_permissions`. |

### Callback `context/1`

`@callback context(any()) :: map()`. Implementado pelo módulo base, que declara
`@behaviour Skeleton.Permission`.

### `unpermit(params, chaves)`

`unpermit(map(), [atom() | String.t()]) :: map()`. Remove cada chave nas formas
string e átomo, sobre as chaves do mapa recebido. Para parâmetros aninhados,
aplique ao submapa. Use listas fixas no código. Para autorização, prefira
`Map.take/2`.

```elixir
Skeleton.Permission.unpermit(%{"name" => "Ana", "role" => "admin"}, [:role])
#=> %{"name" => "Ana"}
```

### `include?(a, b)`

`include?(list(), list()) :: boolean()`. `true` se **ao menos um** item de `b`
está em `a`.

```elixir
Skeleton.Permission.include?([:can_show], [:can_show, :can_update]) #=> true
```

## Skeleton.Permission.Controller

`use Skeleton.Permission.Controller, permission: ModuloBase`. A opção
`:permission` é obrigatória; sem ela a compilação falha com `Permission required`.

Funções geradas:

| Função | Retorno |
| --- | --- |
| `check_permission(conn, modulo, permissao)` | `conn`; se negado, status 401 e `halted: true` |
| `check_permission(conn, modulo, permissao, fn conn, contexto -> contexto end)` | idem |
| `permit_params(conn, modulo, permissao)` | `conn` com `params` substituído pelo retorno de `permit/2` |

Com `conn.halted`, todas devolvem o `conn` sem fazer nada. `permit_params` não
verifica a permissão nem chama `preload_data`: chame `check_permission` antes.

Funções públicas do módulo (usadas pelas geradas):

- `do_check_permission(conn, modulo_base, modulo, permissao, ctx_fun)`
- `do_permit_params(conn, modulo_base, modulo, permissao)`
- `build_permission_context(conn, modulo_base, modulo, ctx_fun)`
- `unauthorized(conn)`: status 401 e `halt`
- `forbidden(conn)`: status 403 e `halt`; a biblioteca não a chama

## Skeleton.Permission.LiveView

`use Skeleton.Permission.LiveView, permission: ModuloBase` (obrigatória).

| Função | Retorno |
| --- | --- |
| `check_permission(socket, modulo, permissao)` | o socket, ou `{:error, socket, :forbidden}` |
| `check_permission(socket, modulo, permissao, fn socket, contexto -> contexto end)` | idem |

Se recebe `{:error, socket, motivo}`, repassa a tupla. Não há `permit_params`.

Funções públicas:

- `do_check_permission(socket, modulo_base, modulo, permissao, ctx_fun)`
- `build_permission_context(socket, modulo_base, modulo, ctx_fun)`
- `forbidden(socket)`: `{:error, socket, :forbidden}`

## Skeleton.Permission.View

`use Skeleton.Permission.View, permission: ModuloBase` (obrigatória).

| Função | Retorno |
| --- | --- |
| `check_permission(conn, modulo, permissao)` | retorno de `check/2` |
| `check_permission(conn, modulo, permissao, contexto)` | idem; `contexto` é mapa ou lista de palavras-chave |
| `preload_permissions(conn, itens, modulo, permissao_ou_lista)` | retorno de `preload_data/3` |

Funções públicas:

- `check_permission(conn, modulo_base, modulo, permissao, contexto)`
- `preload_permissions(conn, itens, modulo_base, modulo, permissoes)`

## Skeleton.Permission.Test

- `check_permission(contexto, modulo, permissao)`: chama `preload_data/2` e
  `check/2`. Não chama `context/1` nem `context/2`.
