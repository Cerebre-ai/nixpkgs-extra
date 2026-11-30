[![Actions Status](https://github.com/Cerebre-ai/nixpkgs-extra/actions/workflows/linux.yml/badge.svg)](https://github.com/Cerebre-ai/nixpkgs-extra/actions)
[![Actions Status](https://github.com/Cerebre-ai/nixpkgs-extra/actions/workflows/darwin.yml/badge.svg)](https://github.com/Cerebre-ai/nixpkgs-extra/actions)

# nixpkgs-extra

Hosts packages:

- cobertura-total-coverage (a small custom program to calculate total coverage from cobertura reports and print it in percentages for Gitlab CI)
- wait-for-it (a small script to wait for UDP/TCP service)
- terraform (only latest) to lock the version, for personal use
- dotnet 9 SDK, final release only (**out of support** since 2026-11-10, evaluating it prints a warning)
- various dotnet 10 SDK patch versions
- various dotnet 11 SDK patch versions

## Combining dotnet SDKs and runtimes

Use `extra.combineDotnetPackages` instead of `dotnetCorePackages.combinePackages` when tests run on several target frameworks.
Otherwise the SDK only finds its own runtime.

```nix
dotnet = extra.combineDotnetPackages [
  extra.dotnet-sdk_11
  dotnetCorePackages.runtime_10_0
  dotnetCorePackages.runtime_9_0
];
```

## How to add new dotnet version

### Automatically

An GH action is run automatically daily and detects new versions.
As soon as they are released and found, a PR to this repo is created. One just needs to accept it.

### Manually

If for some reason you want to do this manually, you can either:

- go to Actions -> Update Dotnet Versions -> click "Run workflow".
- or to do it locally:

Call the below script with the proper version argument:

```bash
# an example
$ nix run .#dotnet-update -- --sdk -o ./pkgs/dotnet/versions/9.0.203.nix 9.0.203
```

And commit the result.
