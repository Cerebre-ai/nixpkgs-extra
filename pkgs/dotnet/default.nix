{ lib, dotnetCorePackages }:
let
  # NOTE: to generate those files run:
  # nix run .#dotnet-update -- --sdk -o ./pkgs/dotnet/versions/9.0.203.nix 9.0.203
  files = builtins.attrNames (builtins.readDir ./versions);

  # Major versions past Microsoft's end of support, mapped to their EOL date.
  # Kept only for projects that still need them; using one prints a warning.
  eol = {
    # "9" = "2026-11-10";
  };

  warnIfEol =
    pname: version: drv:
    let
      major = lib.versions.major version;
    in
    if eol ? ${major} then
      lib.warn "${pname} ${version}: .NET ${major} reached end of support on ${eol.${major}} and no longer receives security fixes. Please upgrade to a supported .NET version." drv
    else
      drv;

  toAttrName = prefix: version: "${prefix}_${builtins.replaceStrings [ "." ] [ "_" ] version}";

  # Each SDK file also builds the runtime and aspnetcore it ships with (e.g. SDK 10.0.405 -> 10.0.16).
  # Expose them too: an SDK sets runtimeconfig to the latest runtime patch it knows of
  # (with TargetLatestRuntimePatch), which nixpkgs' runtimes may not have yet.
  forFile =
    f:
    let
      sdkVersion = lib.removeSuffix ".nix" f;
      major = lib.versions.major sdkVersion;
      set = dotnetCorePackages.buildDotnetSdk ./versions/${f};
      runtimeVersion = set."release_${major}_0";
    in
    [
      {
        name = toAttrName "dotnet-sdk" sdkVersion;
        value = warnIfEol "dotnet-sdk" sdkVersion set.sdk;
      }
      {
        name = toAttrName "dotnet-runtime" runtimeVersion;
        value = warnIfEol "dotnet-runtime" runtimeVersion set."runtime_${major}_0";
      }
      {
        name = toAttrName "dotnet-aspnetcore" runtimeVersion;
        value = warnIfEol "dotnet-aspnetcore" runtimeVersion set."aspnetcore_${major}_0";
      }
    ];
in
builtins.listToAttrs (lib.concatMap forFile files)
