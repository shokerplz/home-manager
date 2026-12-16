{
  self,
  inputs,
  withSystem,
  ...
}: {
  flake.homeConfigurations."ikovalev@main-pc" = withSystem "x86_64-linux" ({
    pkgs-unstable,
    self',
    ...
  }:
    inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = pkgs-unstable;
      extraSpecialArgs = {
        inherit (self'.packages) my-neovim camoufox-mcp;
        claude-desktop = inputs.claude-desktop.packages.x86_64-linux.default;
      };
      modules = [
        self.homeModules.commonLinuxDesktop
        ./_packages.nix
        ./_programs.nix
        {
          home = {
            username = "ikovalev";
            homeDirectory = "/home/ikovalev";
            stateVersion = "24.11";
          };

          programs.noctalia.settings = {
            notification.monitors = ["DP-2"];
            brightness.enable_ddcutil = true;
          };

          # An out-of-memory kill of one child process must not stop the whole app
          # (systemd's default for scopes is OOMPolicy=stop).
          xdg.configFile."systemd/user/app-com.anthropic.Claude-.scope.d/oom.conf".text = ''
            [Scope]
            OOMPolicy=continue
          '';
        }
      ];
    });
}
