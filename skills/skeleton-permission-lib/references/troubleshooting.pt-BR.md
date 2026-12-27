[English](troubleshooting.md) | [Português (Brasil)](troubleshooting.pt-BR.md)

# Erros comuns e soluções

| Sintoma | Causa | Solução |
| --- | --- | --- |
| `** (RuntimeError) Permission required` na compilação | `use` do adaptador sem `permission:` | Informe `permission: AppWeb.Permission` |
| `FunctionClauseError` em `check/2` | Permissão sem cláusula (ou nome digitado errado) | Adicione a cláusula e termine com `check(_, _), do: false` |
| `FunctionClauseError` em `permit/2` | `permit_params` sem cláusula | Defina `permit/2` para a permissão |
| `KeyError` no contexto dentro de uma view | `context/2` não roda na view | Passe os dados na chamada |
| `KeyError :params` no LiveView | O socket não tem `params` | Use a função do quarto argumento |
| `BadMapError` ou `KeyError` com `current_user` | Usuário `nil` | Verifique `logged_in?/1` antes ou use casamento de padrão |
| `Enumerable` não implementado para `Ecto.Association.NotLoaded` | Associação não carregada | Implemente `preload_data`; na view use `preload_permissions` |
| Ação executa mesmo negada | `conn.halted` ou tupla de erro não tratados | Use `case` ou `resolve/2` |
| Parâmetros não filtrados na action | Uso do argumento `params` antigo | Leia `conn.params` |
| Resposta não enviada ao negar | A biblioteca só define status e `halt` | Envie a resposta no `case` ou no `fallback` |
| Aviso "this clause ... cannot match" em `check_permission` | Dois adaptadores no mesmo módulo | Deixe apenas um |
| `check_permission` devolve booleano onde se esperava socket | Adaptador de View usado antes do de LiveView | Remova o de View desse módulo |
| Teste esperava `:unauthorized` e veio `:forbidden` (ou o inverso) | Hex 2.1.1 e branch principal diferem | Case com `{:error, socket, _}` |
| `check/2` funciona no teste, mas não no app | O teste monta o contexto à mão | Confira `context/1` e `context/2` |

## Depurando

No `iex -S mix`, monte o contexto e chame as funções:

```elixir
context = %{current_user: %{company_id: 1, role: "admin"}, project: %{company_id: 1}}
AppWeb.ProjectPermission.check(:can_update, context)
```
