# combinePackages, but with the sdk dir copied instead of symlinked.
# Binary SDKs resolve symlinks to find their root and would only see their own runtime.
{ dotnetCorePackages }:
packages:
(dotnetCorePackages.combinePackages packages).overrideAttrs (
  wrapper:
  let
    src = wrapper.src.overrideAttrs (env: {
      postBuild =
        env.postBuild
        +
        # bash
        ''
          for sdk in "$out"/share/dotnet/sdk/*; do
            target=$(readlink -f "$sdk")
            rm "$sdk"
            cp -r "$target" "$sdk"
          done
        '';
    });
  in
  {
    inherit src;
    passthru = wrapper.passthru // {
      unwrapped = src;
    };
  }
)
