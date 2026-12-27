defmodule SkeletonPermission.MixProject do
  use Mix.Project

  @version "2.1.1"
  @source_url "https://github.com/skeleton-elixir/skeleton_permission"
  @maintainers [
    "Diego Nogueira",
    "Jhonathas Matos"
  ]

  def project do
    [
      name: "SkeletonPermission",
      app: :skeleton_permission,
      version: @version,
      elixir: "~> 1.8",
      elixirc_paths: elixirc_paths(Mix.env()),
      package: package(),
      source_url: @source_url,
      description: description(),
      maintainers: @maintainers,
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      docs: docs()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:ex_doc, ">= 0.0.0", only: :dev, runtime: false},
      {:plug_cowboy, "~> 2.0"}
    ]
  end

  # ExDoc configuration (`mix docs`).
  defp docs do
    [
      main: "readme",
      source_ref: "master",
      # The CHANGELOG mentions functions that have since been removed.
      skip_undefined_reference_warnings_on: ["CHANGELOG.md", "CHANGELOG.pt-BR.md"],
      extras: [
        "README.md",
        "README.pt-BR.md",
        "CHANGELOG.md",
        "CHANGELOG.pt-BR.md",
        "LICENSE"
      ]
    ]
  end

  defp description() do
    "Skeleton Permission helps you manage all the authorization in your system,
    whether through Controllers, Resolvers (Absinthe), Views or LiveViews."
  end

  defp elixirc_paths(:test), do: ["lib", "test/app", "test/app_web"]
  defp elixirc_paths(_), do: ["lib"]

  defp package do
    [
      maintainers: @maintainers,
      licenses: ["MIT"],
      files:
        ~w(lib skills CHANGELOG.md CHANGELOG.pt-BR.md LICENSE mix.exs README.md README.pt-BR.md),
      links: %{
        "GitHub" => @source_url,
        "Changelog" => "#{@source_url}/blob/master/CHANGELOG.md"
      }
    ]
  end
end
