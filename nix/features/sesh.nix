{
  # Behavior is shared; each host supplies its own sessions and project roots.
  flake.homeModules.sesh =
    { lib, pkgs, ... }:
    {
      programs.sesh = {
        enable = true;
        # Rex multi-host support, pending NixOS/nixpkgs#600090.
        package =
          if lib.versionOlder pkgs.sesh.version "2.36.0" then
            pkgs.sesh.overrideAttrs (
              final: old:
              {
                version = "2.36.0";
                src = old.src.override {
                  tag = "v${final.version}";
                  hash = "sha256-55M+bOQv8XzeHsoqZ/Z8NcutX0XK1EUb8kzdNwJCoLM=";
                };
                vendorHash = "sha256-l7q2N97OYcb8ycUzyt2R40Tg6DXE1SQwjydUOlOgRZo=";
              }
              // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
                # Sesh's shell mocks expect "rex", not the absolute path of a
                # locally installed Rex.app. Only PATH lookup needs to succeed.
                preCheck = (old.preCheck or "") + ''
                  mkdir -p "$TMPDIR/test-bin"
                  ln -s "$(type -P false)" "$TMPDIR/test-bin/rex"
                  export PATH="$TMPDIR/test-bin:$PATH"
                '';
              }
            )
          else
            pkgs.sesh;
        settings = {
          multiplexer = "auto";
          rex.all_hosts = true;
        };
        enableAlias = false;
        enableTmuxIntegration = true;
        # The shared CLI's programs.zoxide already installs this binary.
        zoxidePackage = null;
        tmuxKey = "o";
      };
    };
}
