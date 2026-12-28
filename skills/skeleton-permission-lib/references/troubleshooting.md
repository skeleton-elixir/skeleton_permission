[English](troubleshooting.md) | [Português (Brasil)](troubleshooting.pt-BR.md)

# Common errors and fixes

| Symptom | Cause | Fix |
| --- | --- | --- |
| `** (RuntimeError) Permission required` at compile time | Adapter `use` without `permission:` | Pass `permission: AppWeb.Permission` |
| `FunctionClauseError` in `check/2` | Permission without a clause (or mistyped name) | Add the clause and end with `check(_, _), do: false` |
| `FunctionClauseError` in `permit/2` | `permit_params` without a clause | Define `permit/2` for the permission |
| `KeyError` on the context inside a view | `context/2` does not run in views | Pass the data in the call |
| `KeyError :params` in LiveView | The socket has no `params` | Use the function given as fourth argument |
| `BadMapError` or `KeyError` with `current_user` | `nil` user | Check `logged_in?/1` first or use pattern matching |
| `Enumerable` not implemented for `Ecto.Association.NotLoaded` | Association not loaded | Implement `preload_data`; in views use `preload_permissions` |
| Action runs even when denied | `conn.halted` or error tuple not handled | Use `case` or `resolve/2` |
| Parameters not filtered in the action | Using the old `params` argument | Read `conn.params` |
| No response sent when denying | The library only sets the status and `halt` | Send the response in the `case` or in the `fallback` |
| Warning "this clause ... cannot match" in `check_permission` | Two adapters in the same module | Keep only one |
| `check_permission` returns a boolean where a socket was expected | View adapter used before the LiveView one | Remove the View one from that module |
| Test expected `:unauthorized` and got `:forbidden` (or the other way around) | Hex 2.1.1 and the main branch differ | Match on `{:error, socket, _}` |
| `check/2` works in the test but not in the app | The test builds the context by hand | Review `context/1` and `context/2` |

## Debugging

In `iex -S mix`, build the context and call the functions:

```elixir
context = %{current_user: %{company_id: 1, role: "admin"}, project: %{company_id: 1}}
AppWeb.ProjectPermission.check(:can_update, context)
```
