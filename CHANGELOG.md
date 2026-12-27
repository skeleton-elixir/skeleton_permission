Não lançado
------
#### Alterações
* Documentação completa (`@moduledoc`, `@doc`, `@spec` e comentários) em português.
* Skill do Claude em `skills/skeleton-permission-lib`, incluída no pacote.
* README reescrito, com os exemplos de pré-carregamento corrigidos.
* Correção do typespec do callback `Skeleton.Permission.context/1` (`any() :: map()`).
* Ferramentas de desenvolvimento atualizadas: dependências do `mix.lock`, `.tool-versions`, `Dockerfile` e configuração do `mix docs`.

#### Já presente na `master` e ainda não publicado no Hex
* No LiveView, a permissão negada devolve `{:error, socket, :forbidden}` (na 2.1.1 era `:unauthorized`) e `Skeleton.Permission.LiveView.unauthorized/1` foi removida.

2.1.1
------
#### Changes
* Live view permission fixed

2.1.0
------
#### Changes
* Added LiveView support

2.0.0
------
#### Changes
* Removed config file.
* Improvements

1.0.0
------
#### Changes
* First release.