[English](CHANGELOG.md) | [Português (Brasil)](CHANGELOG.pt-BR.md)

Unreleased
------
#### Changes
* Complete documentation (`@moduledoc`, `@doc`, `@spec` and comments) in English.
* Brazilian Portuguese versions of the README, CHANGELOG and skill (`*.pt-BR.md` files).
* Claude skill in `skills/skeleton-permission-lib`, included in the package.
* README rewritten, with the preloading examples fixed.
* Fixed the typespec of the `Skeleton.Permission.context/1` callback (`any() :: map()`).
* Updated development tooling: `mix.lock` dependencies, `.tool-versions`, `Dockerfile` and `mix docs` configuration.

#### Already on `master` and not yet published to Hex
* In LiveView, a denied permission returns `{:error, socket, :forbidden}` (in 2.1.1 it was `:unauthorized`) and `Skeleton.Permission.LiveView.unauthorized/1` was removed.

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