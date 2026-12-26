{
  self,
  inputs,
  withSystem,
  ...
}: {
  flake.homeConfigurations."ikovalev@pocket4" = withSystem "x86_64-linux" ({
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
        ({
          lib,
          pkgs,
          ...
        }: let
          screenRotation = pkgs.writeShellScript "pocket4-screen-rotation" ''
            ${lib.getExe' pkgs.coreutils "stdbuf"} -oL ${lib.getExe' pkgs.iio-sensor-proxy "monitor-sensor"} --accel 2>&1 |
              while IFS= read -r line; do
                case "$line" in
                  *"orientation: normal,"*|*"orientation changed: normal"*) transform=0 ;;
                  *"orientation: left-up,"*|*"orientation changed: left-up"*) transform=1 ;;
                  *"orientation: bottom-up,"*|*"orientation changed: bottom-up"*) transform=2 ;;
                  *"orientation: right-up,"*|*"orientation changed: right-up"*) transform=3 ;;
                  *) continue ;;
                esac

                ${lib.getExe' pkgs.hyprland "hyprctl"} eval \
                  "hl.monitor({ output = 'eDP-1', mode = '1600x2560@144', position = 'auto', scale = 1.6, transform = $transform })
                   hl.config({ input = { touchdevice = { transform = $transform }, tablet = { transform = $transform } } })"
              done
          '';
        in {
          home = {
            username = "ikovalev";
            homeDirectory = "/home/ikovalev";
            stateVersion = "24.11";
          };

          wayland.windowManager.hyprland.settings = {
            monitor = lib.mkBefore [
              {
                output = "eDP-1";
                mode = "1600x2560@144";
                position = "auto";
                scale = 1.6;
                transform = 3;
              }
            ];

            config.input = {
              touchdevice.transform = 3;
              tablet.transform = 3;
            };

            on = lib.mkAfter [
              {
                _args = [
                  "hyprland.start"
                  (lib.generators.mkLuaInline "function() hl.exec_cmd('${screenRotation}') end")
                ];
              }
            ];
          };
        })
      ];
    });
}
