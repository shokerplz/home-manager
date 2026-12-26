{...}: {
  flake.homeModules.desktopHyprland = {
    config,
    lib,
    pkgs,
    ...
  }: let
    ipc = "${lib.getExe config.programs.noctalia.package} msg";

    # Hyprland reads a Lua config; these build its hl.bind and hl.dsp calls.
    lua = lib.generators.mkLuaInline;
    luaString = lib.generators.toLua {};
    bind = keys: action: {_args = [keys (lua action)];};
    bindWith = options: keys: action: {_args = [keys (lua action) options];};
    exec = command: "hl.dsp.exec_cmd(${luaString command})";
    # Works on the lock screen and repeats while held down.
    heldKey = {
      locked = true;
      repeating = true;
    };
  in {
    # keyd maps Cmd+C/V to Ctrl+C/V (dotfiles roles/graphical.nix); in terminals
    # the mapper rebinds them to Ctrl+Shift+C/V on focus change. Classes are
    # normalized by the mapper: lowercase, non-alphanumerics become "-".
    xdg.configFile."keyd/app.conf".text =
      lib.concatMapStrings (class: ''
        [${class}]
        command.c = C-S-c
        command.v = C-S-v

      '') [
        "alacritty"
        "kitty"
        "foot"
        "wezterm"
        "org-wezfurlong-wezterm"
        "com-mitchellh-ghostty"
        "konsole"
      ];

    services.udiskie = {
      enable = true;
      automount = true;
      notify = true;
      tray = "auto";
    };

    home.sessionVariables = {
      WLR_NO_HARDWARE_CURSORS = "1";
      NIXOS_OZONE_WL = "1";
    };

    home.packages = with pkgs; [
      wl-clipboard
      wtype
      nautilus
      loupe
      mpv
      celluloid
      evince
      file-roller
      gnome-calculator
      gnome-text-editor
      gnome-calendar
      pavucontrol
      blueman
      networkmanagerapplet
      zenity
      nwg-displays
      wlr-randr
      wev
    ];

    # Per-machine files loaded by hyprland.lua; they must exist.
    # nwg-displays writes monitors.lua and workspaces.lua, gaming.lua is edited by hand.
    home.activation.createHyprlandHostFiles = ''
      mkdir -p "$HOME/.config/hypr"
      for name in monitors workspaces gaming; do
        if [ ! -f "$HOME/.config/hypr/$name.lua" ]; then
          echo "-- Settings for this machine only" > "$HOME/.config/hypr/$name.lua"
        fi
      done
    '';

    xdg.portal = {
      enable = true;
      xdgOpenUsePortal = true;
      extraPortals = with pkgs; [
        xdg-desktop-portal-hyprland
        xdg-desktop-portal-gtk
      ];
    };

    wayland.windowManager.hyprland = {
      enable = true;
      xwayland.enable = true;
      # Starts graphical-session.target; xdg-desktop-portal refuses to run without it,
      # and links and files then do not open.
      systemd.enable = true;
      configType = "lua";

      # Loaded before the settings below, so those win over the per-machine files.
      extraLuaFiles.machine = ''
        require("monitors")
        require("workspaces")
        require("gaming")
      '';

      settings = {
        monitor = [
          {
            output = "";
            mode = "preferred";
            position = "auto";
            scale = 1;
          }
        ];

        config = {
          general = {
            gaps_in = 5;
            gaps_out = 10;
            border_size = 2;
            col = {
              active_border = {
                colors = ["rgba(33ccffee)" "rgba(00ff99ee)"];
                angle = 45;
              };
              inactive_border = "rgba(595959aa)";
            };
            layout = "dwindle";
            allow_tearing = false;
            resize_on_border = true;
            extend_border_grab_area = 20;
            hover_icon_on_border = true;
          };

          decoration = {
            rounding = 10;
            dim_inactive = false;

            blur = {
              enabled = true;
              size = 3;
              passes = 1;
            };
          };

          animations.enabled = true;

          dwindle = {
            preserve_split = true;
            smart_split = true;
          };

          misc = {
            force_default_wallpaper = 0;
            disable_hyprland_logo = true;
            disable_splash_rendering = true;
            animate_manual_resizes = true;
            # Follow xdg-activation requests: notification clicks and opened links focus the app.
            focus_on_activate = true;
            # Variable refresh rate for fullscreen windows only (games capped below the monitor's rate).
            vrr = 2;
          };

          cursor.no_hardware_cursors = true;

          input = {
            kb_layout = "us,ru";
            follow_mouse = 1;
            touchpad.natural_scroll = true;
            sensitivity = -0.7;
          };
        };

        curve = {
          _args = [
            "myBezier"
            {
              type = "bezier";
              points = [[0.05 0.9] [0.1 1.05]];
            }
          ];
        };

        animation = [
          {
            leaf = "windows";
            enabled = true;
            speed = 7;
            bezier = "myBezier";
          }
          {
            leaf = "windowsOut";
            enabled = true;
            speed = 7;
            bezier = "default";
            style = "popin 80%";
          }
          {
            leaf = "border";
            enabled = true;
            speed = 10;
            bezier = "default";
          }
          {
            leaf = "borderangle";
            enabled = true;
            speed = 8;
            bezier = "default";
          }
          {
            leaf = "fade";
            enabled = true;
            speed = 7;
            bezier = "default";
          }
          {
            leaf = "workspaces";
            enabled = true;
            speed = 6;
            bezier = "default";
          }
        ];

        env = [
          {_args = ["XCURSOR_THEME" "macOS"];}
          {_args = ["XCURSOR_SIZE" "24"];}
        ];

        window_rule = [
          {
            match.class = "^(pavucontrol)$";
            float = true;
            size = "(monitor_w*0.6) (monitor_h*0.6)";
            center = true;
          }
          {
            match.class = "^(blueman-manager)$";
            float = true;
            size = "(monitor_w*0.5) (monitor_h*0.6)";
            center = true;
          }
          {
            match.class = "^(nm-connection-editor)$";
            float = true;
            size = "(monitor_w*0.5) (monitor_h*0.6)";
            center = true;
          }
          {
            match.title = "^(Calendar)$";
            float = true;
            center = true;
          }
        ];

        bind =
          [
            (bind "CTRL + Q" "hl.dsp.window.close()")
            (bind "SUPER + M" "hl.dsp.exit()")
            (bind "ALT + V" "hl.dsp.window.float({ action = 'toggle' })")
            (bind "SUPER + SPACE" (exec "${ipc} panel-toggle launcher"))
            (bind "SUPER + SHIFT + F" "hl.dsp.window.fullscreen()")
            (bind "CTRL + SPACE" (exec "hyprctl switchxkblayout all next"))
            (bind "SUPER + SHIFT + V" (exec "${ipc} panel-toggle clipboard"))
            (bind "SUPER + Tab" "hl.dsp.window.cycle_next()")
            (bind "SUPER + SHIFT + Tab" "hl.dsp.window.cycle_next({ next = false })")
            (bind "Print" (exec "${ipc} screenshot-region"))
          ]
          ++ lib.concatMap (number: [
            (bind "SUPER + ${number}" "hl.dsp.focus({ workspace = ${number} })")
            (bind "SUPER + SHIFT + ${number}" "hl.dsp.window.move({ workspace = ${number} })")
          ]) ["1" "2" "3" "4" "5" "6" "7" "8" "9"]
          ++ [
            (bindWith heldKey "XF86AudioRaiseVolume" (exec "${ipc} volume-up"))
            (bindWith heldKey "XF86AudioLowerVolume" (exec "${ipc} volume-down"))
            (bindWith heldKey "XF86MonBrightnessUp" (exec "${ipc} brightness-up"))
            (bindWith heldKey "XF86MonBrightnessDown" (exec "${ipc} brightness-down"))

            (bindWith {locked = true;} "XF86AudioMute" (exec "${ipc} volume-mute"))
            (bindWith {locked = true;} "XF86AudioPlay" (exec "${ipc} media toggle"))
            (bindWith {locked = true;} "XF86AudioNext" (exec "${ipc} media next"))
            (bindWith {locked = true;} "XF86AudioPrev" (exec "${ipc} media previous"))

            (bindWith {mouse = true;} "SHIFT + ALT + mouse:272" "hl.dsp.window.drag()")
            (bindWith {mouse = true;} "SHIFT + ALT + mouse:273" "hl.dsp.window.resize()")
          ];

        on =
          map (command: {
            _args = ["hyprland.start" (lua "function() hl.exec_cmd(${luaString command}) end")];
          }) [
            "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1"
            # v4 (Qt) showed English dates; v5 follows LC_TIME, which is nl_NL here.
            "env LC_TIME=en_US.UTF-8 ${lib.getExe config.programs.noctalia.package}"
            "env KEYD_BIN=${lib.getExe' pkgs.keyd "keyd"} ${lib.getExe' pkgs.keyd "keyd-application-mapper"}"
          ];
      };
    };
  };
}
